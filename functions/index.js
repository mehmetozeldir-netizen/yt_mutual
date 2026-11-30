const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");

initializeApp();
const db = getFirestore();

async function notify(uid, title, body, metadata = {}, notificationId) {
  if (!uid) return;
  const notifications = db.collection("users").doc(uid).collection("notifications");
  const notificationRef = notificationId ? notifications.doc(notificationId) : notifications.doc();
  await notificationRef.set({
    title,
    body,
    ...metadata,
    readAt: null,
    createdAt: FieldValue.serverTimestamp(),
  });
}

// Campaign submissions are moderated before they enter the public discovery feed.
exports.notifyCampaignSubmitted = onDocumentCreated("campaigns/{campaignId}", async (event) => {
  const campaign = event.data && event.data.data();
  if (!campaign) return;
  await notify(campaign.ownerUid, "İçeriğin incelemeye alındı",
    "Gönderin yönetici kontrolünden sonra keşfet ekranında yayınlanacak.",
    { type: "campaign_submitted", campaignId: event.params.campaignId }, "campaign_submitted_" + event.params.campaignId);
});

// Award a small, idempotent creator contribution bonus only after moderation approval.
// No points are ever granted for YouTube views, likes, comments, or subscriptions.
exports.handleCampaignModeration = onDocumentUpdated("campaigns/{campaignId}", async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status !== "pending" || !["active", "rejected"].includes(after.status)) return;

  const campaignId = event.params.campaignId;
  if (after.status === "active" && after.ownerUid) {
    const userRef = db.collection("users").doc(after.ownerUid);
    const ledgerRef = userRef.collection("walletTransactions").doc("campaign_" + campaignId);
    await db.runTransaction(async (transaction) => {
      const [userSnap, ledgerSnap] = await Promise.all([
        transaction.get(userRef),
        transaction.get(ledgerRef),
      ]);
      if (!userSnap.exists || ledgerSnap.exists) return;
      transaction.update(userRef, { points: FieldValue.increment(5) });
      transaction.create(ledgerRef, {
        amount: 5,
        reason: "Onaylanan içerik katkısı",
        source: "campaign_approval",
        sourceId: campaignId,
        createdAt: FieldValue.serverTimestamp(),
      });
    });
    await notify(after.ownerUid, "İçeriğin yayınlandı",
      "İçeriğin onaylandı. İçerik katkısı için 5 puan cüzdanına eklendi.",
      { type: "campaign_approved", campaignId }, "campaign_approved_" + campaignId);
  } else if (after.ownerUid) {
    await notify(after.ownerUid, "İçeriğin onaylanmadı",
      after.moderationNote || "Gönderin yayın kurallarına uygun bulunmadı. Düzenleyip yeniden gönderebilirsin.",
      { type: "campaign_rejected", campaignId }, "campaign_rejected_" + campaignId);
  }
});

// This callable is intentionally limited to trusted administrators. It never trusts
// a role field stored in a client-editable Firestore document.
exports.adminGrantPoints = onCall(async (request) => {
  if (!request.auth || request.auth.token.admin !== true) {
    throw new HttpsError("permission-denied", "Yönetici yetkisi gerekli.");
  }
  const uid = String(request.data && request.data.uid || "");
  const amount = Number(request.data && request.data.amount);
  const reason = String(request.data && request.data.reason || "").trim();
  if (!uid || !Number.isInteger(amount) || amount < 1 || amount > 500 || reason.length < 3 || reason.length > 120) {
    throw new HttpsError("invalid-argument", "Geçerli kullanıcı, 1-500 arası puan ve açıklama girilmelidir.");
  }
  const userRef = db.collection("users").doc(uid);
  const ledgerRef = userRef.collection("walletTransactions").doc();
  await db.runTransaction(async (transaction) => {
    const userSnap = await transaction.get(userRef);
    if (!userSnap.exists) throw new HttpsError("not-found", "Kullanıcı bulunamadı.");
    transaction.update(userRef, { points: FieldValue.increment(amount) });
    transaction.create(ledgerRef, {
      amount, reason, source: "admin_adjustment",
      grantedBy: request.auth.uid,
      createdAt: FieldValue.serverTimestamp(),
    });
  });
  return { success: true, transactionId: ledgerRef.id };
});

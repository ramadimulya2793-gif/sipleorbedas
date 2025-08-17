import { onRequest } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import * as admin from "firebase-admin";

admin.initializeApp();

export const sendNotification = onRequest(async (request, response) => {
  const { title, body, token } = request.body;

  const payload = {
    notification: {
      title,
      body,
    },
    token,
  };

  try {
    await admin.messaging().send(payload);
    response.status(200).send({ success: true });
  } catch (error) {
    logger.error("Error sending notification:", error);
    response.status(500).send({ success: false, error: "Error sending notification" });
  }
});

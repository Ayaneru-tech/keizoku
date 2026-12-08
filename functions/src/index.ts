import {createHash} from "node:crypto";

import {initializeApp} from "firebase-admin/app";
import {
  DocumentSnapshot,
  DocumentReference,
  QueryDocumentSnapshot,
  getFirestore,
} from "firebase-admin/firestore";
import {Message, getMessaging} from "firebase-admin/messaging";
import * as logger from "firebase-functions/logger";
import {setGlobalOptions} from "firebase-functions/v2";
import {onDocumentCreated} from "firebase-functions/v2/firestore";

initializeApp();
setGlobalOptions({maxInstances: 10});

type PushTarget = {
  token: string;
  references: DocumentReference[];
};

type PushContent = {
  title: string;
  body: string;
  data: Record<string, string>;
};

const invalidTokenErrorCodes = new Set([
  "messaging/invalid-registration-token",
  "messaging/registration-token-not-registered",
]);

export const notifyNewNayami = onDocumentCreated(
  "nayami/{nayamiId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
      return;
    }

    const authorID = stringValue(snapshot, "userId");
    if (!authorID) {
      logger.warn("質問にuserIdがないため通知を中止しました", {
        nayamiId: event.params.nayamiId,
      });
      return;
    }

    const firestore = getFirestore();
    const [tokenSnapshot, blockedSnapshot] = await Promise.all([
      firestore.collectionGroup("pushTokens").get(),
      firestore
        .collectionGroup("blockedUsers")
        .where("blockedUserId", "==", authorID)
        .get(),
    ]);

    const blockedRecipientIDs = new Set(
      blockedSnapshot.docs.flatMap((document) => {
        const recipientID = document.ref.parent.parent?.id;
        return recipientID ? [recipientID] : [];
      })
    );
    const tokenDocuments = tokenSnapshot.docs.filter((document) => {
      const recipientID = document.ref.parent.parent?.id;
      return Boolean(
        recipientID &&
        recipientID !== authorID &&
        !blockedRecipientIDs.has(recipientID)
      );
    });

    await sendNotification(
      tokenDocuments,
      {
        title: "悩み広場",
        body: "新しい質問が投稿されました",
        data: {
          type: "nayami",
          nayamiID: event.params.nayamiId,
        },
      },
      event.id
    );
  }
);

export const notifyNayamiReply = onDocumentCreated(
  "nayami/{nayamiId}/replies/{replyId}",
  async (event) => {
    const snapshot = event.data;
    if (!snapshot) {
      return;
    }

    const replyAuthorID = stringValue(snapshot, "userId");
    if (!replyAuthorID) {
      logger.warn("返信にuserIdがないため通知を中止しました", {
        nayamiId: event.params.nayamiId,
        replyId: event.params.replyId,
      });
      return;
    }

    const firestore = getFirestore();
    const nayamiReference = firestore.collection("nayami").doc(event.params.nayamiId);
    const nayamiSnapshot = await nayamiReference.get();
    if (!nayamiSnapshot.exists) {
      return;
    }

    const recipientID = stringValue(nayamiSnapshot, "userId");
    if (!recipientID || recipientID === replyAuthorID) {
      return;
    }

    const blockedUserSnapshot = await firestore
      .collection("users")
      .doc(recipientID)
      .collection("blockedUsers")
      .doc(replyAuthorID)
      .get();
    if (blockedUserSnapshot.exists) {
      return;
    }

    const tokenSnapshot = await firestore
      .collection("users")
      .doc(recipientID)
      .collection("pushTokens")
      .get();

    await sendNotification(
      tokenSnapshot.docs,
      {
        title: "悩み広場",
        body: "あなたの質問に返信がありました",
        data: {
          type: "nayami_reply",
          nayamiID: event.params.nayamiId,
          replyID: event.params.replyId,
        },
      },
      event.id
    );
  }
);

async function sendNotification(
  tokenDocuments: QueryDocumentSnapshot[],
  content: PushContent,
  eventID: string
): Promise<void> {
  const targetsByToken = new Map<string, PushTarget>();

  for (const document of tokenDocuments) {
    const token = document.get("token");
    if (typeof token !== "string" || token.length === 0) {
      continue;
    }

    const existingTarget = targetsByToken.get(token);
    if (existingTarget) {
      existingTarget.references.push(document.ref);
    } else {
      targetsByToken.set(token, {token, references: [document.ref]});
    }
  }

  const targets = Array.from(targetsByToken.values());
  const collapseID = createHash("sha256").update(eventID).digest("hex");
  let successCount = 0;
  let failureCount = 0;

  for (let offset = 0; offset < targets.length; offset += 500) {
    const batch = targets.slice(offset, offset + 500);
    const messages: Message[] = batch.map((target) => ({
      token: target.token,
      notification: {
        title: content.title,
        body: content.body,
      },
      data: content.data,
      apns: {
        headers: {
          "apns-push-type": "alert",
          "apns-priority": "10",
          "apns-collapse-id": collapseID,
        },
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    }));

    const response = await getMessaging().sendEach(messages);
    successCount += response.successCount;
    failureCount += response.failureCount;

    const invalidReferences = response.responses.flatMap((result, index) => {
      const errorCode = result.error?.code;
      return errorCode && invalidTokenErrorCodes.has(errorCode)
        ? batch[index].references
        : [];
    });
    await Promise.allSettled(invalidReferences.map((reference) => reference.delete()));
  }

  logger.info("悩み広場のプッシュ通知を送信しました", {
    type: content.data.type,
    successCount,
    failureCount,
  });
}

function stringValue(
  snapshot: DocumentSnapshot,
  field: string
): string | undefined {
  const value = snapshot.get(field);
  return typeof value === "string" && value.length > 0 ? value : undefined;
}

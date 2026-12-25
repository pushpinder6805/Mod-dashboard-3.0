import getURL from "discourse/lib/get-url";
import { withPluginApi } from "discourse/lib/plugin-api";
import { i18n } from "discourse-i18n";

export default {
  name: "mash-review-dashboard-notifications",

  initialize() {
    withPluginApi((api) => {
      if (!api.registerNotificationTypeRenderer) {
        return;
      }

      api.registerNotificationTypeRenderer(
        "mash_review_note_mention",
        (NotificationTypeBase) => {
          return class extends NotificationTypeBase {
            get icon() {
              return "at";
            }

            get description() {
              const topicTitle =
                this.notification.data.topic_title ||
                this.notification.fancy_title;

              if (topicTitle) {
                return i18n(
                  "mash_review_dashboard.notifications.mentioned_in_note_with_topic",
                  { topic_title: topicTitle }
                );
              }

              return i18n(
                "mash_review_dashboard.notifications.mentioned_in_note"
              );
            }

            get linkHref() {
              const reviewItemId = this.notification.data.review_item_id;
              if (reviewItemId) {
                return getURL(`/review?review_item=${reviewItemId}`);
              }

              return super.linkHref;
            }
          };
        }
      );
    });
  },
};

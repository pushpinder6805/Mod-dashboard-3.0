# frozen_string_literal: true

module ::MashReviewDashboard
  class NotifyNoteMentions
    MENTION_REGEX = /(?:^|[^\w.@])@([A-Za-z0-9][A-Za-z0-9._-]{0,59})/

    def self.extract_usernames(text)
      return [] if text.blank?

      text
        .to_s
        .scan(MENTION_REGEX)
        .flatten
        .flat_map do |username|
          normalized = username.downcase
          trimmed = normalized.sub(/[._-]+\z/, "")
          if trimmed.present? && trimmed != normalized
            [normalized, trimmed]
          else
            [normalized]
          end
        end
        .uniq
    end

    def self.recipients(item:, note:, actor:, previous_content: nil)
      topic = item.topic
      return [] if topic.blank?

      current_usernames = extract_usernames(note.content)
      return [] if current_usernames.empty?

      previous_usernames = extract_usernames(previous_content)
      new_usernames = current_usernames - previous_usernames
      return [] if new_usernames.empty?

      staff_group = Group.find_by(id: Group::AUTO_GROUPS[:staff])
      return [] if staff_group.blank?

      staff_group
        .users
        .where(active: true, staged: false, username_lower: new_usernames)
        .where.not(id: actor.id)
        .select { |user| Guardian.new(user).can_see?(topic) }
    end

    def self.deliver(item:, note:, actor:, recipients:)
      topic = item.topic
      return [] if topic.blank? || recipients.blank?

      post = item.post || topic.first_post
      post_number = post&.post_number || 1

      recipients.each do |recipient|
        create_notification(recipient, actor, item, note, topic, post_number)
        enqueue_email(recipient, actor, item, note)
      end

      recipients
    end

    def self.create_notification(
      recipient,
      actor,
      item,
      note,
      topic,
      post_number
    )
      notification_data = {
        message: "mash_review_dashboard.notifications.mentioned_in_note",
        display_username: actor.username,
        topic_title: topic.title.to_s.truncate(150),
        note_excerpt: note.content.to_s.truncate(120),
        review_item_id: item.id,
        note_id: note.id
      }

      Notification.create!(
        notification_type: Notification.types[:mash_review_note_mention],
        user_id: recipient.id,
        topic_id: topic.id,
        post_number: post_number,
        data: notification_data.to_json,
        skip_send_email: true
      )
    end
    private_class_method :create_notification

    def self.enqueue_email(recipient, actor, item, note)
      Jobs.enqueue(
        :mash_review_note_mention_email,
        recipient_id: recipient.id,
        actor_id: actor.id,
        item_id: item.id,
        note_id: note.id
      )
    end
    private_class_method :enqueue_email
  end
end

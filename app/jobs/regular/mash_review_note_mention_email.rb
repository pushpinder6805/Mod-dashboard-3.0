# frozen_string_literal: true

module ::Jobs
  class MashReviewNoteMentionEmail < ::Jobs::Base
    def execute(args)
      return if !SiteSetting.mash_review_dashboard_enabled

      recipient = User.find_by(id: args[:recipient_id])
      actor = User.find_by(id: args[:actor_id])
      item = MashReviewDashboard::ReviewItem.find_by(id: args[:item_id])
      note = MashReviewDashboard::ReviewNote.find_by(id: args[:note_id])
      topic = item&.topic

      return if recipient.blank? || actor.blank? || item.blank? || note.blank?
      return if topic.blank?
      return if recipient.id == actor.id
      return if !recipient.active? || recipient.staged? || !recipient.staff?
      return if recipient.email.blank?
      return if !Guardian.new(recipient).can_see?(topic)

      post = item.post || topic.first_post
      post_number = post&.post_number || 1
      review_url = "#{Discourse.base_url}/review?review_item=#{item.id}"
      post_url =
        "#{Discourse.base_url}/t/#{topic.slug}/#{topic.id}/#{post_number}"

      message =
        MashReviewDashboard::NoteMentionMailer.mentioned(
          recipient,
          actor: actor,
          topic: topic,
          note: note,
          review_url: review_url,
          post_url: post_url
        )

      Email::Sender.new(message, :mash_review_note_mention, recipient).send
    end
  end
end

# frozen_string_literal: true

module ::MashReviewDashboard
  class NoteMentionMailer < ActionMailer::Base
    include Email::BuildEmailHelper

    def mentioned(recipient, actor:, topic:, note:, review_url:, post_url:)
      build_email(
        recipient.email,
        template: "mash_review_note_mention_mailer",
        recipient_user: recipient,
        actor_username: actor.username,
        topic_title: topic.title,
        note_excerpt: quoted_excerpt(note.content),
        review_url: review_url,
        post_url: post_url,
        include_respond_instructions: false
      )
    end

    private

    def quoted_excerpt(content)
      normalized = content.to_s.gsub(/\r\n?/, "\n").truncate(1000)
      escaped = ERB::Util.html_escape(normalized)
      escaped.lines.map { |line| "> #{line}" }.join
    end
  end
end

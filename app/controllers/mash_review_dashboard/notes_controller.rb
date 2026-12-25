# frozen_string_literal: true

module ::MashReviewDashboard
  class NotesController < BaseController
    def create
      item = find_visible_review_item(params[:item_id])
      content = params.require(:content).to_s.strip
      raise Discourse::InvalidParameters.new(:content) if content.blank?

      note = nil
      notified_users = []
      ReviewItem.transaction do
        note = item.notes.create!(content: content, created_by: current_user)
        notified_users =
          NotifyNoteMentions.recipients(
            item: item,
            note: note,
            actor: current_user
          )
        event_data = { note_id: note.id }
        if notified_users.present?
          event_data[:mentioned_user_ids] = notified_users.map(&:id)
        end
        item.events.create!(
          action: "note_created",
          actor: current_user,
          data: event_data
        )
      end

      NotifyNoteMentions.deliver(
        item: item,
        note: note,
        actor: current_user,
        recipients: notified_users
      )

      render json: {
               note: note_json(note),
               notified_users: notified_users.map { |user| user_json(user) }
             }
    end

    def update
      note = ReviewNote.find(params[:id])
      guardian.ensure_can_see!(note.review_item.topic)
      content = params.require(:content).to_s.strip
      raise Discourse::InvalidParameters.new(:content) if content.blank?

      previous_content = note.content
      notified_users = []
      ReviewItem.transaction do
        note.update!(content: content, updated_by: current_user)
        notified_users =
          NotifyNoteMentions.recipients(
            item: note.review_item,
            note: note,
            actor: current_user,
            previous_content: previous_content
          )
        event_data = {
          note_id: note.id,
          previous_content: previous_content,
          new_content: content
        }
        if notified_users.present?
          event_data[:mentioned_user_ids] = notified_users.map(&:id)
        end
        note.review_item.events.create!(
          action: "note_edited",
          actor: current_user,
          data: event_data
        )
      end

      NotifyNoteMentions.deliver(
        item: note.review_item,
        note: note,
        actor: current_user,
        recipients: notified_users
      )

      render json: {
               note: note_json(note),
               notified_users: notified_users.map { |user| user_json(user) }
             }
    end

    private

    def note_json(note)
      {
        id: note.id,
        content: note.content,
        created_by: user_json(note.created_by),
        updated_by: user_json(note.updated_by),
        created_at: note.created_at,
        updated_at: note.updated_at
      }
    end
  end
end

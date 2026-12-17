# frozen_string_literal: true

module SpreeRedirections
  class Redirection < Spree.base_class
    # Stripe-style ids ("redir_xxxxxxxxxx") for the Admin/Store API and the import rows'
    # polymorphic `item`. Same prefix and Sqids encoding the 5.x port computed by hand, so
    # ids already handed out stay valid.
    has_prefix_id :redir

    RELATIVE_URL_FORMAT = %r{\A/(?!/)[a-zA-Z0-9/\-_?&=]*\z}

    validates :http_status, :old_url, :new_url, :store_url, presence: true
    validates :old_url,
              uniqueness: {
                scope: :store_url,
                conditions: -> { where(deleted_at: nil) },
                message: ->(_object, _data) { I18n.t('spree.redirection.errors.uniqueness_for_store_url') }
              }, format: {
                with: RELATIVE_URL_FORMAT,
                message: ->(_object, _data) { I18n.t('spree.redirection.errors.relative_old_url') }
              }
    validate :correct_http_status
    validate :existing_store
    validate :external_new_url_format
    validate :internal_new_url_format
    validate :not_admin_redirection

    default_scope -> { where(deleted_at: nil).order(created_at: :desc) }
    scope :with_archival, -> { unscoped.where.not(deleted_at: nil).order(deleted_at: :desc) }

    # Soft delete (archive). Validations are skipped on purpose: a legacy row whose
    # store_url no longer matches a known host must still be archivable.
    def destroy(current_user:)
      update_columns(deleted_at: Time.current, deleted_by: current_user, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations
    end

    self.whitelisted_ransackable_attributes = %w[id store_url old_url new_url http_status external_redirection
                                                 created_at created_by updated_at deleted_at deleted_by]
    self.whitelisted_ransackable_associations = %w[]
    self.whitelisted_ransackable_scopes = %w[]

    def self.model_name
      ActiveModel::Name.new(self, nil, 'Redirection')
    end

    private

    def correct_http_status
      return if %w[301 302 303].include?(http_status)

      errors.add(:http_status, I18n.t('spree.errors.invalid_http_status'))
    end

    def existing_store
      return if SpreeRedirections::Hosts.known?(store_url)

      errors.add(:store_url, I18n.t('spree.errors.store_not_found'))
    end

    def external_new_url_format
      return if new_url.blank? || !external_redirection

      allowed_prefixes =
        if Rails.env.development?
          %w[http://www. https://www.]
        else
          %w[https://www.]
        end

      return if allowed_prefixes.any? { |prefix| new_url.start_with?(prefix) }

      errors.add(:new_url, I18n.t('spree.redirection.errors.invalid_url'))
    end

    def internal_new_url_format
      return if new_url.blank? || external_redirection
      return if RELATIVE_URL_FORMAT.match?(new_url)

      errors.add(:new_url, I18n.t('spree.redirection.errors.relative_new_url'))
    end

    def not_admin_redirection
      return unless /admin/i.match?(old_url) || /admin/i.match?(new_url)

      errors.add(:old_url, I18n.t('spree.redirection.errors.redirection_to_admin')) if /admin/i.match?(old_url)
      errors.add(:new_url, I18n.t('spree.redirection.errors.redirection_to_admin')) if /admin/i.match?(new_url)
    end
  end
end

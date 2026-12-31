Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self
    policy.style_src :self
    policy.img_src :self, :blob # Local room photos never leave the browser.
    policy.object_src :none
    policy.base_uri :none
    policy.form_action :self
    policy.frame_ancestors :self # The design editor embeds its own preview.
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[style-src]
end

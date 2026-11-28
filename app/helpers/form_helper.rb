# frozen_string_literal: true

module FormHelper
  def edit_form_props(inputs, action, defer_autosave_clear: false)
    return nil unless form_validation(inputs, action)

    props = form_props(inputs, action, defer_autosave_clear:)
    props[:inputs].push(update_input).push(submit_field)
    props[:inputs] = props[:inputs].reject(&:empty?)
    props
  end

  def new_form_props(inputs, action, defer_autosave_clear: false)
    return nil unless form_validation(inputs, action)

    props = form_props(inputs, action, defer_autosave_clear:)
    props[:inputs].push(submit_field)
    props[:inputs] = props[:inputs].reject(&:empty?)
    props
  end

  def quick_create_form_props(inputs, action)
    return nil unless form_validation(inputs, action)

    new_form_props(inputs, action)
  end

  private

  # `defer_autosave_clear` opts a form into the Shared concern's
  # confirmed-success clearing (see Shared#format_success /
  # Toast's autosaveClearKey) instead of the default eager clear-on-submit,
  # for controllers that set `flash[:autosave_clear_key]` on success.
  def form_props(inputs, action, defer_autosave_clear: false)
    props = { inputs: }
    props[:action] = action
    props[:deferAutosaveClear] = true if defer_autosave_clear
    # Scopes the autosave draft to the signed-in user (see useAutoSave.js /
    # ApplicationController#autosave_key_for_path) so it never crosses
    # between two accounts on a shared browser. Omitted for forms rendered
    # without a signed-in user (e.g. the secret-share comment form).
    props[:userId] = current_user.id if respond_to?(:user_signed_in?) && user_signed_in?
    props
  end

  def submit_field
    {
      id: 'submit',
      name: 'commit',
      type: 'submit',
      value: t('common.actions.submit'),
      dark: true
    }
  end

  def update_input
    { id: '_method', name: '_method', type: 'hidden', value: 'patch' }
  end

  def form_validation(inputs, action)
    inputs.instance_of?(Array) && action
  end
end

# frozen_string_literal: true
module MomentsFormHelper
  include MoodsHelper
  include CategoriesHelper
  include StrategiesHelper
  include FormHelper

  def new_moment_props
    new_form_props(moment_form_inputs, moments_path, defer_autosave_clear: true)
  end

  def edit_moment_props
    edit_form_props(moment_form_inputs(edit: true), moment_path(@moment), defer_autosave_clear: true)
  end

  private

  def base_input_props(field, type, label, group: false)
    FormInput.new(
      id: "moment_#{field}",
      type:,
      name: "moment[#{field}]#{group ? '[]' : ''}",
      label: t(label)
    )
  end

  def text_input_props(field, type, label, required: false)
    base_input_props(field, type, label)
      .with_value(@moment[field])
      .with_attributes(required:, dark: true)
  end

  def switch_input_props(field, label, options = {})
    attrs = {
      value: options.fetch(:value, true),
      uncheckedValue: options.fetch(:unchecked_value, false),
      checked: options[:checked],
      dark: true,
      info: options[:info]
    }
    attrs[:name] = options[:name] if options.key?(:name)
    attrs.compact!
    switch = base_input_props(field, 'switch', label).with_attributes(attrs)
    hidden = FormInput.new(
      id: "moment_#{field}_hidden",
      type: 'hidden',
      name: "moment[#{field}]",
      label: nil
    ).with_attributes(value: '0')
    [hidden, switch]
  end

  def quick_create_input_props(model_relation, form_props)
    model_name = model_relation.name.downcase
    base_input_props(model_name, 'quickCreate', "#{model_name.pluralize}.plural", group: true)
      .with_attributes(
        placeholder: t('common.form.search_by_keywords'),
        checkboxes: checkboxes_for(model_relation),
        formProps: form_props
      )
  end

  def moment_name
    text_input_props('name', 'text', 'common.name', required: true)
  end

  def moment_why
    label_key = @moment.fix.present? ? 'why_legacy' : 'why'
    input = text_input_props('why', 'textareaTemplate', "moments.form.#{label_key}", required: true)
    @moment.fix.present? ? input : input.with_attributes(options: options_for_templates(current_user.moment_templates))
  end

  def moment_fix
    return [] if @moment.fix.blank?

    text_input_props('fix', 'textarea', 'moments.form.fix_legacy')
  end

  def moment_category
    quick_create_input_props(@categories, quick_create_category_props)
  end

  def moment_mood
    quick_create_input_props(@moods, quick_create_mood_props)
  end

  def moment_strategy
    quick_create_input_props(@strategies, quick_create_strategy_props)
  end

  def moment_comment
    switch_input_props('comment', 'comment.allow_comments',
                       checked: @moment.comment,
                       info: t('comment.hint'))
  end

  def moment_publishing(edit)
    switch_input_props('publishing', 'moments.form.draft_question',
                       name: 'publishing',
                       value: '0',
                       unchecked_value: '1',
                       checked: edit ? !@moment.published? : @moment.published?)
  end

  def moment_bookmarked
    checked = params[:bookmarked] ? true : @moment.bookmarked
    switch_input_props('bookmarked', 'moments.form.bookmarked_question',
                       checked:,
                       info: t('moments.form.bookmarked_info'))
  end

  def moment_display_resources
    switch_input_props('resource_recommendations', 'moments.form.resource_recommendations_question',
                       checked: @moment.resource_recommendations)
  end

  def moment_make_public
    switch_input_props('make_public', 'moments.form.make_public_question',
                       checked: @moment.make_public,
                       info: t('moments.form.make_public_info'))
  end

  def moment_form_inputs(edit: false)
    inputs = [
      moment_name,
      moment_why,
      moment_fix,
      moment_category,
      moment_mood,
      moment_strategy,
      get_viewers_input(@viewers, 'moment', 'moments', @moment),
      moment_comment,
      moment_publishing(edit),
      moment_bookmarked,
      moment_display_resources,
      moment_make_public
    ]
    inputs.flatten.map(&:to_h)
  end

  def checkboxes_for(data)
    data.map do |item|
      { id: item.slug, label: item.name, value: item.id, checked: data_for(item)&.include?(item.id) }
    end
  end

  def data_for(item)
    case item.class.name
    when 'Category'
      ids = @moment.categories.pluck(:id)
      if params[:category].present? && ids.empty?
        category = Category.friendly.find_by(slug: params[:category])
        ids << category.id if category
      end
      ids
    when 'Mood'
      @moment.moods.pluck(:id)
    when 'Strategy'
      @moment.strategies.pluck(:id)
    end
  end

  def options_for_templates(data)
    data.map do |item|
      { id: item.slug, label: item.name, value: item.description, selected: item.id.to_s == params[:templateId].to_s }
    end
  end
end

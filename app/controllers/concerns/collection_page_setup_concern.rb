# frozen_string_literal: true
module CollectionPageSetupConcern
  extend ActiveSupport::Concern

  included do
    helper_method :page_collection, :setup_collection
  end

  def page_collection(collection, model_name, filters_model = {}, includes: [])
    name = params[:search]
    search_filters = params[:filters]
    model = Object.const_get(model_name.capitalize)
    search = model.where(
      'name ilike ? AND user_id = ?',
      "%#{name}%",
      current_user.id
    ).includes(includes)
    user = model.where(user_id: current_user.id).includes(includes)
    user = apply_filters(user, search_filters, filters_model[:filters]) if search_filters.present?
    setup_collection(collection, user, search, name)
    @multiselect_checkboxes = filters_model[:checkboxes]
    @page_new = t("#{model_name.pluralize}.new")
  end

  def setup_collection(collection, user, search, name)
    search_query = search.exists? && name.present? ? search : user.all
    @pagy, records = pagy(:offset, search_query.order(created_at: :desc))
    instance_variable_set(collection.to_s, records)
  end

  private

  def apply_filters(user, search_filters, filters_model)
    filtered_user = user
    search_filters.each do |filter|
      filtered_user = filtered_user.where(filters_model[filter])
    end
    filtered_user.count.positive? ? filtered_user : user
  end
end

# frozen_string_literal: true
module CommonMethods
  extend ActiveSupport::Concern

  def mood_names_and_slugs
    return unless self.class.reflect_on_association(:moods)

    names_and_slugs_hash(moods.pluck(:name, :slug), 'moods')
  end

  def category_names_and_slugs
    return unless self.class.reflect_on_association(:categories)

    names_and_slugs_hash(categories.pluck(:name, :slug), 'categories')
  end

  def selected_ids(element)
    values = public_send(element)
    return Array(values).map(&:to_i) if values

    public_send(element.pluralize).pluck(:id)
  end

  def elements_array_data(elements)
    elements.each do |element|
      values = send(element)
      next if values.nil?

      klass = element.capitalize.constantize
      elements = assignable_elements(klass, Array(values).map(&:to_i))
      send("#{element.pluralize}=", elements)
    end
  end

  private

  def assignable_elements(klass, ids)
    klass.where(user_id:, id: ids)
  end

  def names_and_slugs_hash(data, model_name)
    data.map { |name, slug| { name:, slug: "/#{model_name}/#{slug}" } }
  end
end

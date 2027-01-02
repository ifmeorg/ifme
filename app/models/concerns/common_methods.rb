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

  def elements_array_data(elements)
    elements.each do |element|
      values = send(element)
      next if values.nil?

      klass = element.capitalize.constantize
      element_ids = Array(values).map(&:to_i)
      send("#{element.pluralize}=", klass.where(user_id:, id: element_ids))
    end
  end

  private

  def names_and_slugs_hash(data, model_name)
    data.map { |name, slug| { name:, slug: "/#{model_name}/#{slug}" } }
  end
end

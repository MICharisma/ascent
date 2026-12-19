# Phlex Component Yielding Patterns

## Overview

When creating Phlex components that accept content blocks, use the proper yielding pattern to ensure blocks execute in the correct context. This is crucial for components that need to render other components or access view helpers from the calling view.

## The Problem: instance_eval vs yield

### ❌ Wrong: Using instance_eval

```ruby
class Views::Components::WrapperComponent < Views::ApplicationView
  def initialize(title:, &block)
    @title = title
    @content_block = block
  end

  def view_template(&)
    div(class: "wrapper") do
      h3 { @title }
      if @content_block
        instance_eval(&@content_block)  # ❌ Executes in component's context
      end
    end
  end
end
```

**Problem**: The block executes in the component's context, so it can't access methods like `Views::Components::OtherComponent(...)` or view helpers from the calling view.

### ✅ Correct: Using yield

```ruby
class Views::Components::WrapperComponent < Views::ApplicationView
  def initialize(title:)
    @title = title
  end

  def view_template(&block)
    div(class: "wrapper") do
      h3 { @title }
      yield if block  # ✅ Executes in calling view's context
    end
  end
end
```

**Solution**: The block executes in the calling view's context, allowing access to all view methods and other components.

## Real Example: ExpandableSection Component

Our `ExpandableSection` component demonstrates this pattern:

```ruby
class Views::Components::ExpandableSection < Views::ApplicationView
  def initialize(title:, count: nil, expanded: false)
    @title = title
    @count = count
    @expanded = expanded
  end

  def view_template(&block)
    div(class: "expandable-section", data: { controller: "expandable-section" }) do
      # Header with toggle button
      button(class: "expandable-header", data: { ... }) do
        div(class: "expandable-title") do
          span { @title }
          span(class: "expandable-count") { "(#{@count})" } if @count
        end
        div(class: "expandable-icon") do
          span(data: { expandable_section_target: "icon" }) { "▶" }
        end
      end
      
      # Content area that yields to the calling view
      div(class: "expandable-content", data: { ... }) do
        yield if block  # ✅ This allows nested components to work
      end
    end
  end
end
```

## Usage in Views

```ruby
# In a view partial
def render_expandable_cities
  Views::Components::ExpandableSection(
    title: "Cities",
    count: @state.cities.count
  ) do
    # This block executes in the view's context, so it can access:
    Views::Components::ItemPreview(
      items: @state.cities,
      limit: 5,
      # ... other args
    ) do |city|
      link_to city.name, city, class: "link city"
    end
  end
end
```

## Key Points

1. **Don't store blocks in instance variables** - Pass them directly to `view_template`
2. **Use `yield` instead of `instance_eval`** - This preserves the calling context
3. **Accept blocks in `view_template(&block)`** - Not in `initialize`
4. **Check for block presence** - Use `yield if block` to avoid errors

## Nested Component Patterns

When components need to render other components, the yielding pattern enables composition:

```ruby
# Parent component yields to child component
Views::Components::ExpandableSection(...) do
  Views::Components::ItemPreview(...) do |item|
    # This inner block also executes in the original view context
    link_to item.name, item, class: "link"
  end
end
```

## Advanced Yielding Patterns: Real Examples

### Interface Yielding: Navigation Component

Our `Navigation` component demonstrates **Interface Yielding**, where the component provides a builder interface for flexible composition:

```ruby
class Views::Components::Navigation < Views::ApplicationView
  def view_template(&block)
    if block
      yield(NavigationBuilder.new(self))  # Pass builder to calling code
    else
      render_default_navigation
    end
    
    nav(class: "main-navigation") do
      @sections.each { |section| render_nav_section(section) }
    end
  end

  def add_section(title, &block)
    section = NavigationSection.new(title)
    yield(section) if block
    @sections << section
  end

  class NavigationBuilder
    def section(title, &block)
      @navigation.add_section(title, &block)
    end
  end
end
```

**Usage:**
```ruby
Views::Components::Navigation() do |nav|
  nav.section("Custom Section") do |section|
    section.link("Special Link", custom_path)
    section.link("Another Link", other_path)
  end
end
```

**Key Advantage:** Interface yielding provides **declarative composition** - callers describe what they want using a fluent, domain-specific interface rather than manually building HTML structures. This makes the component more intuitive and prevents structural mistakes.

### Collecting mountain columns before rendering

`MountainChart` accepts the editor’s `ratings:` collection or a block that adds candidates in order. The block runs before the chart draws its axes and columns. Each `candidacy` call adds a `CandidateRating` and returns `nil`, keeping the configuration out of the markup.

```ruby
Views::Mountains::MountainChart(baseline: 250) do |chart|
  chart.candidacy(first, rating: 400, approved: true)
  chart.candidacy(second, rating: 0)
  chart.candidacy(third)
end
```

A zero rating puts the dot at the bottom. Omitting the rating leaves the candidate unrated. The chart fetches policy-position counts for the whole set before drawing the columns. The editor shares each rating and its input ID with the list and hidden fields.

## Auto-Include Convention

All views that inherit from `ApplicationView` automatically include their corresponding namespace module:

- `Views::Issues::ShowView` automatically includes `Views::Issues`
- `Views::Mountains::MountainChart` automatically includes `Views::Mountains` 
- `Views::Candidacies::EditView` automatically includes `Views::Candidacies`

This allows you to use Kit components without the full namespace:

```ruby
class Views::Mountains::MountainChart < Views::ApplicationView
  def view_template
    div(class: "mountain-chart") do
      YAxisLabels()           # Instead of Views::Mountains::YAxisLabels()
      CandidateColumn(...)    # Instead of Views::Mountains::CandidateColumn(...)
      
      # Module methods are also available:
      position = calculate_label_position(rating)  # From Views::Mountains
    end
  end
end
```

## Expandable Helper

All views inherit a powerful `expandable` helper that automatically creates ExpandableSection components with `#any?` checks:

**Signature:** `expandable(context, collection_or_symbol, title: nil, &block)`

**Pattern 1: Association Symbol**
```ruby
# Context object + association symbol
expandable(@city, :offices) do |offices|
  ItemPreview(@city, :offices, 3) do |office|
    link_to office.name, office, class: "link office"
  end
end
```

**Pattern 2: Pre-computed Collection**
```ruby
# Context object + computed collection with custom title
active_elections = @city.elections.active
expandable(@city, active_elections, title: "Active Elections") do |elections|
  elections.each { link_to it.name, it, class: "link election" }
end
```

**Pattern 3: Collection without Context**
```ruby
# No context needed for standalone collections
expandable(nil, some_collection, title: "Items") do |items|
  items.each { render ItemPartial(item: it) }
end
```

**Future Expansion:**
```ruby
# Array context for complex where clauses (not implemented yet)
expandable([@topic, @state], :stances) # Will raise NotImplementedError
```

**Key Benefits:**
- **Consistent API** - context first, collection/symbol second
- **Automatic `#any?` check** - only renders if collection has items
- **Automatic count** - shows item count in section header
- **Smart title generation** - humanizes association names automatically
- **Future-proof** - designed for complex multi-object filtering

## Reference

For more details on Phlex yielding patterns, see the official documentation:
[Phlex Components: Yielding](https://www.phlex.fun/components/yielding.html)

## Common Pitfalls

- **Symptom**: "undefined method" errors when calling other components in blocks
- **Cause**: Using `instance_eval` instead of `yield`
- **Solution**: Convert to the proper yielding pattern shown above
- **Result**: Blocks execute in the correct context with access to all view methods
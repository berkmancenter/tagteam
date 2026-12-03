/* globals $ */
this.observeTagSortControls = function () {
  var sortTags = function () {
    var sortBy = $('#sort-tags-by').val()
    var direction = $('#sort-tags-direction').val() === 'desc' ? -1 : 1
    var list = $('#tag-cloud')

    var items = list.children('li').get().map(function (element) {
      var tag = $(element).find('.tag')

      return {
        element: element,
        frequency: Number(tag.data('tag-frequency')),
        name: String(tag.data('tag-name'))
      }
    })

    items.sort(function (a, b) {
      if (sortBy === 'frequency' && a.frequency !== b.frequency) {
        return direction * (a.frequency - b.frequency)
      }
      if (sortBy === 'frequency') {
        return a.name.localeCompare(b.name)
      }
      return direction * a.name.localeCompare(b.name)
    })

    list.append(items.map(function (item) { return item.element }))
  }

  $('#sort-tags-by, #sort-tags-direction').on('change', sortTags)
}

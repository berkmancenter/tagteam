/* globals $ */
this.observeTagFilterControls = function () {
  var filterTags = function (e) {
    if (e) {
      e.preventDefault()
    }

    var filter = $('#filter-by').val().toLowerCase()

    $('#tag-cloud li').each(function () {
      $(this).toggle($(this).find('.tag').text().toLowerCase().indexOf(filter) !== -1)
    })
  }

  $('#reset-filter').on('click', function (e) {
    e.preventDefault()
    $('#filter-by').val('')
    $('#tag-cloud li').show()
  })

  $('#filter-button').on('click', filterTags)
  $('#filter-by').on('input', function () { filterTags() })
}

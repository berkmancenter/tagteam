/* globals $ */
$(document)
  .on('click', '.hub_feed_more_control, .republished_feed_more_control', toggleListItemMetadata)
  .on('click', '.bookmark-collections-toggler', toggleAllBookmarkCollections)

function toggleListItemMetadata (e) {
  e.preventDefault()

  var element = $(this)

  if (element.hasClass('more_details_included')) {
    hideListItemMetadata(element)
  } else {
    showListItemMetadata(element)
  }
}

function hideListItemMetadata (element) {
  element.removeClass('more_details_included')
  element.closest('li').find('.metadata').addClass('d-none')
  element.find('.fa').removeClass('fa-caret-down').addClass('fa-caret-right')
}

function showListItemMetadata (element) {
  element.addClass('more_details_included')
  element.closest('li').find('.metadata').removeClass('d-none')
  element.find('.fa').removeClass('fa-caret-right').addClass('fa-caret-down')
}

function toggleAllBookmarkCollections (e) {
  e.preventDefault()

  var toggler = $(this)
  var opening = !toggler.hasClass('more_details_all_open')

  $('.hub_feed_more_control, .republished_feed_more_control').each(function (index, el) {
    if (opening) {
      showListItemMetadata($(el))
    } else {
      hideListItemMetadata($(el))
    }
  })

  toggler.toggleClass('more_details_all_open', opening)
  toggler.find('.fa')
    .toggleClass('fa-caret-down', opening)
    .toggleClass('fa-caret-right', !opening)
}

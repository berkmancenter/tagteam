/* globals $, bootstrap */
// Open the tab the address points at.
$(function () {
  $('.scoreboard .nav-tabs a').each(function () {
    if (location.href.indexOf($(this).attr('href')) !== -1) {
      bootstrap.Tab.getOrCreateInstance(this).show()
    }
  })
})

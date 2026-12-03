/* globals $ */
$(function () {
  $('#hub_search_form .datepicker').datepicker({
    changeMonth: true,
    changeYear: true,
    yearRange: 'c-500:+0',
    dateFormat: 'mm/dd/yy',
    onChangeMonthYear: function (year, month, inst) {
      var day = inst.currentDay !== 0 ? inst.currentDay : new Date().getDate()
      var newDate = new Date(month + '/' + day + '/' + year)

      $(this).val($.datepicker.formatDate('mm/dd/yy', newDate))
      $(this).datepicker('setDate', newDate)
    }
  })

  var searchForm = $('#hub_search_form')
  // Make sure it won't submit empty fields
  searchForm.on('submit', function () {
    $(this).find(':input').filter(function () {
      return !this.value
    }).prop('disabled', true)

    return true
  })
  // Un-disable form fields when page loads, in case they click back after submission
  searchForm.find(':input').prop('disabled', false)
})

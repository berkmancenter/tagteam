/* global $ */
$(function () {
  var $checkbox = $('#admin_setting_require_admin_approval_for_all');

  if ($checkbox.length > 0) {
    $('div.domains input').attr('readonly', $checkbox.prop('checked'));
    $checkbox.on('change', function () {
      $('div.domains').toggleClass('disabled', $checkbox.prop('checked'));
      $('div.domains input').attr('readonly', $checkbox.prop('checked'));
    });
  }
});

/* global $ */
$.extend({
  observeSearchSelectControl () {
    $(document)
      .off('click.searchSelect')
      .on('click.searchSelect', '.search_select_control', function (e) {
        e.preventDefault();

        var container = $(this).closest('ul');

        $(this).closest('li.search_select').remove();

        if (container.children('li').length === 0) {
          $('input#add_roles').prop('disabled', true);
        }
      });
  },

  observeAutocomplete (url, rootId, paramName, containerId, elementClass, singleValue) {
    function split (val) {
      return val.split(/,\s*/);
    }

    function extractLast (term) {
      return split(term).pop();
    }

    // One set of handlers for each field, however often this is called.
    const namespace = '.userAutocomplete' + rootId.replace(/\W/g, '');

    $(document)
      .off(namespace)
      .on('keydown' + namespace, rootId, function (event) {
        var autocomplete = $(this).autocomplete('instance');

        if (event.keyCode === $.ui.keyCode.TAB && autocomplete && autocomplete.menu.active) {
          event.preventDefault();
        }
      })
      .on('focusin' + namespace, rootId, function () {
        if ($(this).autocomplete('instance')) {
          return;
        }

        $(this)
          .autocomplete({
            source (request, response) {
              $.getJSON(url, {
                term: extractLast(request.term)
              }, response);
            },
            search () {
              const term = extractLast(this.value);
              if (term.length < 2) {
                return false;
              }
            },
            focus () {
              return false;
            },
            select (event, ui) {
              if (singleValue === true) {
                $(containerId).empty();
              }

              const node = $('<li>').attr('class', elementClass);
              node.append($('<input type="hidden" />').attr('name', paramName + '[]').val(ui.item.value));
              node.append(document.createTextNode(ui.item.label));
              node.append('<span class="search_select_control"> X </span>');
              $(containerId).show().append(node);
              $('input#add_roles').prop('disabled', false);
              this.value = '';
              return false;
            }
          });
      });
  }
});

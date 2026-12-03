//
//= require jquery
//= require rails-ujs
//= require jquery-ui/widgets/autocomplete
//= require jquery-ui/widgets/datepicker
//= require jquery-ui/widgets/dialog
//= require popper
//= require bootstrap
//= require trix
//= require_tree .
//
/* global $, jQuery, bootstrap, grecaptcha */
(function ($) {
  var editorCount = 0;
  var openPopover = null;
  var openPopoverElement = null;

  function split (val) {
    return val.split(/,\s*/);
  }

  function extractLast (term) {
    return split(term).pop();
  }

  function closePopover () {
    if (openPopover) {
      openPopover.dispose();
      openPopover = null;
      openPopoverElement = null;
    }
  }

  $.extend({
    rootPath: function () {
      return '/';
    },
    showSpinner: function () {
      $('#spinner').show();
    },
    hideSpinner: function () {
      $('#spinner').hide();
    },
    // Reads a cookie, or writes one when a value is given.
    // Options: expires (in days) and path.
    cookie: function (name, value, options) {
      if (value === undefined) {
        var found;
        $.each(document.cookie.split(/;\s*/), function (i, pair) {
          var position = pair.indexOf('=');
          if (decodeURIComponent(pair.slice(0, position)) === name) {
            found = decodeURIComponent(pair.slice(position + 1));
            return false;
          }
        });
        return found;
      }

      options = options || {};
      var cookie = encodeURIComponent(name) + '=' + encodeURIComponent(value);
      if (options.expires) {
        cookie += '; expires=' + new Date(Date.now() + options.expires * 864e5).toUTCString();
      }
      cookie += '; path=' + (options.path || '/') + '; SameSite=Lax';
      document.cookie = cookie;
      return value;
    },
    showMajorError: function (jqXHR, textStatus, errorThrown) {
      if (window.console && console.log) {
        console.log(jqXHR);
        console.log(textStatus);
        console.log(errorThrown);
      }
      if (errorThrown !== '' && textStatus !== 'abort') {
        $('<div></div>')
          .html("There appears to have been an error.<br/><p class='error'>" + jqXHR.responseText + '</p>')
          .dialog({ modal: true, width: 700, height: 'auto' });
      }
      if (typeof grecaptcha !== 'undefined') {
        grecaptcha.reset();
      }
    },
    // Lists shown inside a dialog are paginated in place.
    observeListPagination: function () {
      $(document).on('click', '.search_results .pagination a, .ui-widget-content .pagination a', function (e) {
        var paginationTarget = $(this).closest('.search_results,.ui-widget-content');
        e.preventDefault();
        $.ajax({
          type: 'GET',
          url: $(this).attr('href'),
          dataType: 'html',
          success: function (html) {
            $(paginationTarget).html(html);
          }
        });
      });
    },
    // Links that open the page they point at in a dialog.
    observeDialogShow: function (rootClass) {
      $(document).on('click', rootClass, function (e) {
        e.preventDefault();
        var windowTitle = $(this).attr('title');
        $.ajax({
          dataType: 'html',
          url: $(this).attr('href'),
          success: function (html) {
            var dialogNode = $('<div><div class="dialog-error alert alert-danger" style="display:none;"></div><div class="dialog-notice alert alert-info" style="display:none;"></div></div>');
            $(dialogNode).append(html);
            $(dialogNode).dialog({
              modal: true,
              width: 600,
              minWidth: 400,
              height: 'auto',
              title: windowTitle,
              close: function () {
                $(this).dialog('destroy').remove();
              }
            });
          }
        });
      });
    },
    // Shows the page at the given URL in a popover attached to an element.
    // A second call for the same element closes its popover.
    showAjaxPopover: function (element, url, options) {
      var reopening = openPopoverElement === element;
      closePopover();
      if (reopening) {
        return;
      }

      $.ajax({
        cache: false,
        dataType: 'html',
        url: url,
        success: function (html) {
          closePopover();
          openPopover = new bootstrap.Popover(element, $.extend({
            container: 'body',
            content: html,
            customClass: 'control-popover',
            html: true,
            placement: 'auto',
            // The content comes from TagTeam itself, and carries attributes
            // the scripts on this page need.
            sanitize: false,
            title: '',
            trigger: 'manual'
          }, options));
          openPopoverElement = element;
          openPopover.show();
        }
      });
    },
    submitTagFilter: function (href, filterType, tagId, newTag, modifyTag) {
      $.ajax({
        dataType: 'html',
        cache: false,
        url: href,
        type: 'post',
        data: { filter_type: filterType, tag_id: tagId, new_tag: newTag, modify_tag: modifyTag },
        success: function () {
          window.location.reload();
        }
      });
    },
    // Replaces a text area with a rich text editor. The text area stays in
    // the form, hidden, and receives the HTML the editor produces.
    initEditor: function (textArea) {
      var $textArea = $(textArea);
      if ($textArea.data('editor')) {
        return;
      }
      if (!textArea.id) {
        editorCount += 1;
        textArea.id = 'rich-text-' + editorCount;
      }

      var editor = $('<trix-editor></trix-editor>').attr({
        'class': 'trix-content form-control',
        input: textArea.id,
        placeholder: $textArea.attr('placeholder'),
        // The label of the text area names the editor that stands in for it.
        'aria-label': $('label[for="' + textArea.id + '"]').first().text().trim() || null
      });
      $textArea.data('editor', true).addClass('rich-text-source').hide().after(editor);
    },
    initBookmarkCollectionChoices: function (hubChoiceId) {
      $.cookie('bookmarklet_hub_choice', hubChoiceId, { expires: 365, path: $.rootPath() });
      $.ajax({
        type: 'GET',
        cache: false,
        url: $.rootPath() + 'hubs/' + hubChoiceId + '/my_bookmark_collections',
        dataType: 'json',
        headers: $.getHeaders(),
        success: function (json) {
          var collection = $('#feed_item_bookmark_collection_id');
          var tagList = $('#feed_item_tag_list');

          $('.bookmark-collection-field').show();
          collection.html('');
          if (json.feeds.length > 0) {
            $(json.feeds).each(function (i, bookmarkCollectionObj) {
              collection.append(
                $('<option />').attr({ value: bookmarkCollectionObj.id }).text(bookmarkCollectionObj.title)
              );
            });
          } else {
            collection.append($('<option />').attr({ value: '' }).text('<New Collection>'));
          }

          if ($.cookie('bookmarklet_bookmark_collection_id_choice') !== undefined) {
            collection.val($.cookie('bookmarklet_bookmark_collection_id_choice'));
          }

          collection.off('change.bookmarklet').on('change.bookmarklet', function () {
            $.cookie('bookmarklet_bookmark_collection_id_choice', $(this).val(), { expires: 365, path: $.rootPath() });
          });

          var autocompleteOffset = 0;
          var lastSelected = false;
          var spinner = $('<i/>', {
            'class': 'fa fa-spinner fa-spin bookmarklet-autocomplete-spinner'
          });

          if (tagList.autocomplete('instance')) {
            tagList.autocomplete('destroy');
          }

          tagList
            .off('keydown.bookmarklet')
            .on('keydown.bookmarklet', function (event) {
              if (event.keyCode === $.ui.keyCode.TAB && $(this).autocomplete('instance').menu.active) {
                event.preventDefault();
              }
            })
            .autocomplete({
              source: function (request, response) {
                $.getJSON($.rootPath() + 'hubs/' + hubChoiceId + '/tags/autocomplete', {
                  term: extractLast(request.term),
                  offset: autocompleteOffset
                }, function (data) {
                  var values = data.items;

                  if (data.more) {
                    values.push({
                      label: '>> LOAD MORE <<',
                      value: 'load_more'
                    });
                  }

                  response(values);
                });
              },
              search: function () {
                // custom minLength
                if (extractLast(this.value).length < 2) {
                  return false;
                }
              },
              focus: function () {
                // prevent value inserted on focus
                return false;
              },
              select: function (event, ui) {
                lastSelected = ui.item;

                if (ui.item.value === 'load_more') {
                  autocompleteOffset += 25;
                  tagList.autocomplete('search');
                  $('.ui-menu-item:contains("LOAD MORE") .ui-menu-item-wrapper').first().append(spinner);

                  // The menu jumps to the top of the page: scroll back to it.
                  setTimeout(function () {
                    var scrollingElement = (document.scrollingElement || document.body);
                    scrollingElement.scrollTop = scrollingElement.scrollHeight;
                  }, 1);

                  return false;
                }

                var terms = split(this.value);
                // remove the current input
                terms.pop();
                // add the selected item
                terms.push(ui.item.value);
                // add placeholder to get the comma-and-space at the end
                terms.push('');
                this.value = terms.join(', ');

                return false;
              },
              minLength: 3
            });

          // Keep the menu open while more suggestions are being loaded.
          tagList.autocomplete('instance').close = function (event) {
            if (!lastSelected || lastSelected.value !== 'load_more') {
              this.cancelSearch = true;
              this._close(event);
              autocompleteOffset = 0;
            }
          };
        }
      });
    },
    initHubFeedItemTagList: function (hubId, feedItemId) {
      $('.feed-item-existing-tags').empty();
      if (feedItemId >= 0) {
        $.ajax({
          type: 'GET',
          cache: false,
          url: $.rootPath() + 'hubs/' + hubId + '/feed_items/' + feedItemId + '/tag_list',
          headers: $.getHeaders(),
          data: {
            allow_remove: true
          },
          success: function (tagList) {
            if ($('<div>').html(tagList).find('a').length > 0) {
              $('.feed-item-existing-tags').append('<p class="form-label">Existing Tags</p>' + tagList);
            }
          }
        });
      }
    },
    initHubFeedItemTagActionsList: function (hubId, feedItemId) {
      $('.feed-item-tags-actions').empty();
      if (feedItemId >= 0) {
        $.ajax({
          type: 'GET',
          cache: false,
          url: $.rootPath() + 'hubs/' + hubId + '/feed_items/' + feedItemId + '/tags_actions',
          headers: $.getHeaders(),
          success: function (tagActionsList) {
            $('.feed-item-tags-actions').append('<p class="form-label">Actions</p>' + tagActionsList);
          }
        });
      }
    },
    observeHubSelector: function (feedItemId) {
      var hubSelector = $('#feed_item_hub_id');

      if ($.cookie('bookmarklet_hub_choice') !== undefined && hubSelector.find('option[value="' + $.cookie('bookmarklet_hub_choice') + '"]').length > 0) {
        // A selection! Set the defaults.
        hubSelector.val($.cookie('bookmarklet_hub_choice'));
      }
      $.initBookmarkCollectionChoices(hubSelector.val());
      $.initHubFeedItemTagList(hubSelector.val(), feedItemId);
      $.initHubFeedItemTagActionsList(hubSelector.val(), feedItemId);
      hubSelector.on('change', function () {
        $.initBookmarkCollectionChoices($(this).val());
        $.initHubFeedItemTagList($(this).val(), feedItemId);
        $.initHubFeedItemTagActionsList($(this).val(), feedItemId);
        $.setEmptyDescriptionNotification();
      });
      $.setEmptyDescriptionNotification();
    },
    initBookmarklet: function (feedItemId) {
      $('.bookmark-collection-field').hide();
      $.observeHubSelector(feedItemId);
      $('.datepicker').datepicker({
        changeMonth: true,
        changeYear: true,
        yearRange: 'c-500:+0',
        dateFormat: 'yy-mm-dd'
      });

      var itemForm = $('.bookmarklet form.feed-item-form');
      itemForm.on('submit', function () {
        var description = $('<div>').html($('#feed_item_description').val()).text().trim();

        if (itemForm.data('notify-empty-description-reminder') === true && !description) {
          return confirm('Description is empty. Do you want to continue?');
        }

        return true;
      });
    },
    setEmptyDescriptionNotification: function () {
      $.ajax({
        url: $.rootPath() + 'hubs/' + $('#feed_item_hub_id').val() + '/settings',
        dataType: 'json',
        cache: false,
        headers: $.getHeaders(),
        success: function (response) {
          $('.bookmarklet form.feed-item-form').data(
            'notify-empty-description-reminder',
            response.bookmarklet_empty_description_reminder === true
          );
        }
      });
    },
    refreshBackgroundActivity: function () {
      $.ajax({
        url: $.rootPath() + 'hubs/background_activity',
        dataType: 'json',
        cache: false,
        success: function (json) {
          $('#activity').html('');
          if (json.running.length === 0) {
            $('#activity').html('<p>No background jobs are currently running.</p>');
          } else {
            $('#activity').html('<ul></ul>');
            $(json.running).each(function (i, job) {
              $('#activity ul').append($('<li>').text(job.description + ' since "' + job.since + '", running for ' + job.running_for));
            });
            if (json.queued > 0) {
              $('#activity ul').append($('<li>').text(json.queued + ' more jobs queued'));
            }
          }
        }
      });
    },
    // Sends a form in the background and replaces it with a message.
    submitInBackground: function (formSelector, message) {
      $(document).on('submit', formSelector, function (e) {
        var form = $(this);
        e.preventDefault();
        $.ajax({
          url: form.attr('action'),
          type: form.attr('method') || 'post',
          data: form.serialize(),
          dataType: 'html',
          success: function () {
            form.html($('<p>').text(message));
          }
        });
      });
    },
    getHeaders: function () {
      return ({
        'Content-Type': 'application/json',
        'X-CSRF-Token': $('meta[name=csrf-token]').attr('content')
      });
    }
  });

  // The rich text editor does not store files.
  document.addEventListener('trix-file-accept', function (event) {
    event.preventDefault();
  });

  $(document).on('click', function (e) {
    // A click on the element the popover belongs to is left to its own handler.
    if (openPopover && $(e.target).closest('.popover').length === 0 && !openPopoverElement.contains(e.target)) {
      closePopover();
    }
  });

  $(document).on('keydown', function (e) {
    if (e.key === 'Escape') {
      closePopover();
    }
  });

  // A link in a popover opens a dialog or another page. The popover closes
  // once the handlers of the link, which read its attributes, have run.
  $(document).on('click', '.control-popover a', function () {
    setTimeout(closePopover, 0);
  });

  $(function () {
    $('#background_jobs').on('click', function (e) {
      e.preventDefault();
      var dialogNode = $('<div><div id="activity"></div></div>');
      $(dialogNode).dialog({
        modal: true,
        height: 'auto',
        width: 600,
        title: 'Background jobs running in this TagTeam',
        create: function () {
          $.refreshBackgroundActivity();
        },
        close: function () {
          $(dialogNode).dialog('destroy').remove();
        },
        buttons: [
          {
            text: 'Refresh',
            click: function () { $.refreshBackgroundActivity(); },
            'class': 'btn btn-primary'
          },
          {
            text: 'Close',
            click: function () {
              $(dialogNode).dialog('close');
            },
            'class': 'btn btn-primary'
          }
        ]
      });
    });

    $.ajaxSetup({
      beforeSend: function () {
        $.showSpinner();
      },
      complete: function () {
        $.hideSpinner();
      },
      error: function (jqXHR, textStatus, errorThrown) {
        $.showMajorError(jqXHR, textStatus, errorThrown);
      }
    });

    $('#new_feed_item,#edit_feed_item').on('submit', function () {
      $.showSpinner();
    });

    $('textarea').not('.noEditor').each(function () {
      $.initEditor(this);
    });

    $('[data-bs-toggle="tooltip"]').each(function () {
      bootstrap.Tooltip.getOrCreateInstance(this);
    });

    var tagDescriptionControls = 'textarea#tag-description,a#submit-tag-description,a#cancel-tag-description';

    function showTagDescription () {
      $(tagDescriptionControls).addClass('d-none');
      $('span#readonly-tag-description,a#update-tag-description').show();
    }

    $(document).on('click', '#update-tag-description', function (e) {
      e.preventDefault();
      $(tagDescriptionControls).removeClass('d-none');
      $('span#readonly-tag-description,a#update-tag-description').hide();
    });

    $(document).on('click', '#apply-old-description', function (e) {
      var $link = $(this);
      e.preventDefault();
      $.ajax({
        cache: false,
        dataType: 'json',
        url: $link.attr('href'),
        type: 'post',
        data: { description: $link.attr('data-old-value') },
        success: function () {
          $('span#readonly-tag-description').text($link.attr('data-old-value')).removeClass('empty');
          $('p.old-description').addClass('d-none');
          showTagDescription();
        },
        error: function () {
        }
      });
    });

    $(document).on('click', '#submit-tag-description', function (e) {
      e.preventDefault();
      $.ajax({
        cache: false,
        dataType: 'json',
        url: $(this).attr('href'),
        type: 'post',
        data: { description: $('textarea#tag-description').val() },
        success: function () {
          if ($('textarea#tag-description').val() !== '') {
            $('span#readonly-tag-description').text($('textarea#tag-description').val()).removeClass('empty');
          }
          showTagDescription();
        },
        error: function () {
        }
      });
    });

    $(document).on('click', '#cancel-tag-description', function (e) {
      e.preventDefault();
      showTagDescription();
    });

    if ($('#logged_in, #bookmarklet-tag-controls-allowed').length > 0) {
      var processAddFilterControl = function (targetElem) {
        var tagId = targetElem.attr('data_id');
        var hubId = targetElem.attr('data_hub_id');
        var filterType = targetElem.attr('data_type');
        var filterHref = targetElem.attr('href');
        var forceConfirm = targetElem.hasClass('force_confirm');
        var needsTag = filterType === 'SupplementTagFilter' || filterType === 'ModifyTagFilter' ||
          (filterType === 'AddTagFilter' && tagId === undefined) ||
          (filterType === 'DeleteTagFilter' && tagId === undefined);

        if (!needsTag) {
          $.submitTagFilter(filterHref, filterType, tagId, '', '');
          return;
        }

        var dialogNode = $('<div><div class="dialog-error alert alert-danger" style="display:none;"></div><div class="dialog-notice alert alert-info" style="display:none;"></div></div>');
        var appliedTags = function (label, tags) {
          if (tags == null || tags === '') {
            return null;
          }
          return $('<div class="tags-applied-list"></div>').attr('data-tags', tags).text(label + tags);
        };
        var tagList = appliedTags('Tags applied: ', targetElem.attr('tag_list'));
        // A question, and the field for its answer, which the question labels.
        var ask = function (question, fieldId) {
          dialogNode.append($('<h2>').append($('<label>').attr('for', fieldId).text(question)));
          dialogNode.append($('<input type="text" class="form-control" />').attr('id', fieldId));
        };

        if (filterType === 'AddTagFilter') {
          ask("Please enter the tag you'd like to add", 'new_tag_for_filter');
        } else if (filterType === 'ModifyTagFilter') {
          if (tagId === undefined) {
            ask('Please enter the tag you want to replace', 'modify_tag_for_filter');
            dialogNode.append('<div id="replace_tag_container"></div>');
          }
          ask('Please enter the replacement tag for: ' + (targetElem.attr('tag_name') || ''), 'new_tag_for_filter');
          tagList = appliedTags('Other tags applied: ', targetElem.attr('other_tags')) || tagList;
        } else if (filterType === 'DeleteTagFilter') {
          ask("Please enter the tag you'd like to remove", 'new_tag_for_filter');
        } else if (filterType === 'SupplementTagFilter') {
          if (tagId === undefined) {
            ask('Please enter the tag you want to supplement', 'supplement_tag_for_filter');
          }
          ask('Please enter the tag to add', 'new_tag_for_filter');
        }
        dialogNode.append('<div id="new_tag_container"></div>');
        dialogNode.append(tagList);

        var submit = function () {
          if (!forceConfirm || confirm('Are you sure you want to add a filter to all feed items?')) {
            var replaceTag;
            if (dialogNode.find('#modify_tag_for_filter').length > 0) {
              replaceTag = dialogNode.find('#modify_tag_for_filter').val();
            }
            if (dialogNode.find('#supplement_tag_for_filter').length > 0) {
              replaceTag = dialogNode.find('#supplement_tag_for_filter').val();
            }
            $.submitTagFilter(filterHref, filterType, tagId, dialogNode.find('#new_tag_for_filter').val(), replaceTag);
          }
          dialogNode.dialog('close');
        };

        dialogNode.dialog({
          modal: true,
          width: 600,
          minWidth: 400,
          height: 'auto',
          title: '',
          create: function () {
            dialogNode.find('#new_tag_for_filter,#modify_tag_for_filter,#supplement_tag_for_filter').autocomplete({
              // On the page, not in the dialog, which would clip the menu.
              appendTo: 'body',
              source: function (request, response) {
                $.getJSON($.rootPath() + 'hubs/' + hubId + '/tags/autocomplete', {
                  tags_applied: dialogNode.find('div.tags-applied-list').data('tags'),
                  term: request.term,
                  offset: 0
                }, function (data) {
                  response(data.items);
                });
              },
              minLength: 2
            });
          },
          close: function () {
            dialogNode.dialog('destroy').remove();
          },
          buttons: [
            {
              click: function () {
                dialogNode.dialog('close');
              },
              text: 'Cancel',
              'class': 'btn btn-primary'
            },
            {
              text: 'Submit',
              type: 'submit',
              click: submit,
              'class': 'btn btn-primary'
            }
          ]
        });

        dialogNode.find('#new_tag_for_filter').on('keypress', function (event) {
          // event 13 is the Enter/Return key
          if (event.which === 13) {
            submit();
          }
        });
      };

      $(document).on('click', '.add_filter_control', function (e) {
        e.preventDefault();
        var targetElem = $(this);

        if (!targetElem.hasClass('hub_tag_filter') || confirm('Are you sure?')) {
          processAddFilterControl(targetElem);
        }
      });
    }

    $(document).on('click', '.control', function (e) {
      e.preventDefault();
      $.showAjaxPopover(this, $(this).attr('href'));
    });

    $.observeDialogShow('.dialog-show');

    $(document).on('click', 'a.add_item_source_to_custom_republished_feed,a.remove_item_source_from_custom_republished_feed', function () {
      $('body').data('item_source_id_for_republishing', $(this).attr('data_item_id'));
      $('body').data('item_source_type_for_republishing', $(this).attr('data_item_type'));
      if ($(this).hasClass('add_item_source_to_custom_republished_feed')) {
        $('body').data('item_effect_for_republishing', 'add');
      } else {
        $('body').data('item_effect_for_republishing', 'remove');
      }
    });

    $(document).on('click', 'a.choose_republished_feed', function (e) {
      e.preventDefault();
      var userId = $('input[name="user_ids[]"]').val();
      var args = {
        search_string: $('#q').val(),
        hub_id: $('body').data('hub_id'),
        input_source: {
          republished_feed_id: $(this).attr('data_id'),
          item_source_type: $('body').data('item_source_type_for_republishing'),
          item_source_id: $('body').data('item_source_id_for_republishing'),
          effect: $('body').data('item_effect_for_republishing'),
          created_by_only_id: (typeof userId === 'undefined' ? false : userId)
        }
      };

      $.ajax({
        cache: false,
        dataType: 'html',
        url: $.rootPath() + 'input_sources',
        type: 'post',
        data: args,
        beforeSend: function () {
          $.showSpinner();
          $('.dialog-error,.dialog-notice').html('').hide();
        },
        complete: function () { $.hideSpinner(); },
        success: function (html) {
          $('.dialog-notice').show().text(html);
        },
        error: function (jqXHR) {
          $('.dialog-error').show().html(jqXHR.responseText);
        }
      });
    });

    $.observeListPagination();

    // Show the search terms unescaped in the address bar.
    if (window.location.pathname.includes('item_search')) {
      var newUrl = window.location.protocol + '//' + window.location.host + window.location.pathname + decodeURIComponent(window.location.search);
      window.history.pushState({ path: newUrl }, '', newUrl);
    }

    $(document).on('click', '.remove-suggestion-toggle', function (e) {
      e.preventDefault();
      var $link = $(this);
      var icon = $link.find('span');
      $.ajax({
        url: $.rootPath() + 'hubs/' + $link.attr('data-hub-id') + '/removed_tag_suggestion',
        type: 'post',
        data: { tag_id: $link.attr('data-tag-id'), remove: icon.hasClass('fa-eye') },
        success: function () {
          icon.toggleClass('fa-eye fa-eye-slash');
          if (icon.hasClass('fa-eye-slash')) {
            $link.attr('title', 'Click to include this tag in the autocomplete tag list.');
          } else {
            $link.attr('title', 'Click to exclude this tag from the autocomplete tag list.');
          }
        }
      });
    });
  });
})(jQuery);

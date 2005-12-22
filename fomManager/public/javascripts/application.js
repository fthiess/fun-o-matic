// Utility Javascript functions used by fomManager

// Some shortcuts to make objects appear and fade
function appear(id) {
	Effect.Appear(id,{duration:0.5,queue:'end'})
}
function fade(id) {
	Effect.Fade(id,{duration:0.5,queue:'end'})
}

// http://mir.aculo.us/articles/2005/11/14/ajax-activity-indicators-with-rails-0-14-3
// Causes a "busy" indicator on a page to automatically appear and disappear as
// AJAX activities start and complete.
Ajax.Responders.register({
  onCreate: function() {
    if($('busy') && Ajax.activeRequestCount>0)
      appear('busy');
  },
  onComplete: function() {
    if($('busy') && Ajax.activeRequestCount==0)
      fade('busy');
  }
});

// http://www.somacon.com/p143.php
// return the value of the radio button that is checked
// return an empty string if none are checked, or
// there are no radio buttons
function getCheckedValue(radioObj) {
	if(!radioObj)
		return "";
	var radioLength = radioObj.length;
	if(radioLength == undefined)
		if(radioObj.checked)
			return radioObj.value;
		else
			return "";
	for(var i = 0; i < radioLength; i++) {
		if(radioObj[i].checked) {
			return radioObj[i].value;
		}
	}
	return "";
}

// Clear out a text field (or other element)
// and then set focus to it
function clearAndFocus(id) {
	$(id).value = ""
	Field.focus(id)
}

// Changes the label on the user entry field when the
// search type is changed; then clears and sets focus
// to the entry field.
function changeSearch(searchTypeLabel, searchTypeText, id) {
	$(searchTypeLabel).innerHTML = 'Search for ' + searchTypeText + ' like'
	clearAndFocus(id)
}

// Used by customer select subpanel to populate both
// visible display of selected payor name, as well as
// a hidden form field containing selected payor's customer id.
function panelSelect() {
	var x=$('id')
	$('payor_name').value = x.options[x.selectedIndex].text
	$('payor').value = x.value
	new Effect.SlideUp('selectSubPanel')
}


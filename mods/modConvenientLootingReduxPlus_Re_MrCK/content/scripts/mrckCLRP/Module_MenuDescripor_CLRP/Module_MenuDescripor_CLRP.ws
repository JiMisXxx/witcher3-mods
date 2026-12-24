class CmrckCLRP_SU_MenuDescriptor
{
	var su_menu_message_cache: string;
	var su_menu_message_fallback_cache: string;
	var su_menu_hovered_option: name;
	var su_menu_hovered_out_count: int;

	var option_id: array<name>;
	var description: array<string>;
	var description_loc_key: array<string>;
	var dynamic_description: array<bool>;

	var menu_scope: string; //Mrck In the original, it was necessary to add a getter.
	var message_fallback: string;
	
	var ingameMenu: CR4IngameMenu; //Mrck Added
	

	function OnShowOptionSubmenu(actionType: int, menuTag: int, id: string, ingameMenu: CR4IngameMenu) { //Mrck Added ingameMenu

		LogChannel('SUMD_MrCK', "OnShowOptionSubmenu(), id=" + id);

		this.ingameMenu = ingameMenu; //Mrck Added
		this.menu_scope = id;
		build();


		this.su_menu_message_fallback_cache = this.message_fallback;
		this.SUMD_displayMessage(this.message_fallback);
	}
	
	function OnOptionPanelNavigateBack() {
		
		this.su_menu_message_fallback_cache = "";
		this.SUMD_displayMessage("");

		LogChannel('SUMD_MrCK', "OnOptionPanelNavigateBack(), menu_left=" + this.menu_scope);
		
		delete this;
	}
	
	function OnOptionSelectionChanged(optionName: name, value: bool) {
		var current_menu: string;
		var message: string;
		var i: int;

		if (!value) {
			if (optionName == this.su_menu_hovered_option || this.su_menu_hovered_out_count > 15) {
				this.SUMD_displayMessage("");
				return;
			}

			this.su_menu_hovered_out_count += 1;

			// an unwanted OUT event was received which didn't match the last IN
			// entry name. Update optionName to simulate a IN event on the previous
			// hovered entry instead, let the logic handle duplicate IN events then
			optionName = this.su_menu_hovered_option;
		}
		else {
			// a hover IN was received, update adequate cache values:
			this.su_menu_hovered_out_count = 0;
			this.su_menu_hovered_option = optionName;
		}

		LogChannel('SUMD_MrCK', "OnOptionSelectionChanged(), optionName=" + optionName);

		message += this.onOptionHovered(this.menu_scope, optionName);

		this.SUMD_displayMessage(message);

		return;
	}

	function OnOptionValueChanged(
		groupId: int,
		optionName: name,
		optionValue: string
		) { 
		var output: string;
		var i: int;

		for (i = 0; i < this.option_id.Size(); i += 1) {
			if (this.option_id[i] != optionName) {
				continue;
			}

			// skip all non-dynamic listeners
			if (!this.dynamic_description[i]) {
				continue;
			}

			if (this.description_loc_key[i] != "") {
				output += GetLocStringByKey(this.description_loc_key[i]);
			}
			else {
				output += this.description[i];
			}
			}

			output = this.dynamicDescription(
			this.menu_scope,
			optionName,
			output,
			optionValue //Mrck Added
		);

		if (output != "") {
			this.SUMD_displayMessage(output);
		}
	}
	
	
	public final function onOptionHovered(menu: string, option: name): string {
		var output: string;
		var dynamic: bool;
		var i: int;

		for (i = 0; i < this.option_id.Size(); i += 1) {
			if (this.option_id[i] != option) {
				continue;
			}

			if (this.description_loc_key[i] != "") {
				output += GetLocStringByKey(this.description_loc_key[i]);
			}
			else {
				output += this.description[i];
			}

			dynamic = dynamic
					|| this.dynamic_description[i];
			}

			if (dynamic) {
			output = this.dynamicDescription(
				menu,
				option,
				output
			);
		}

		return output;
	}
	
	protected final function onHover(
		option_id: name,
		/// if the popup must contain a raw unlocalized string then this parameter
		/// can provide it:
		optional description: string,
		/// if the popup must contain a localized string then this parameter can
		/// provide the key of that localized string:
		optional description_loc_key: string,
		/// if set to true, the system will redirect the current description that
		/// may have been obtained from `description` or `description_loc_key`
		/// and send them to 

		optional dynamic_description: bool
	) {
			this.option_id.PushBack(option_id);
			this.description.PushBack(description);
			this.description_loc_key.PushBack(description_loc_key);
			this.dynamic_description.PushBack(false);
	}

	/// like onHover but appends a dynamic variant that will go through
	/// dynamicDescription to be dynamically edited afterward.
	protected final function onHoverDynamic(
		option_id: name,
		/// if the popup must contain a raw unlocalized string then this parameter
		/// can provide it:
		optional description: string,
		/// if the popup must contain a localized string then this parameter can
		/// provide the key of that localized string:
		optional description_loc_key: string
	) {
			this.option_id.PushBack(option_id);
			this.description.PushBack(description);
			this.description_loc_key.PushBack(description_loc_key);
			this.dynamic_description.PushBack(true);
	}

	/// Sets a popup that's displayed when no hover is currently being displayed
	/// after hovering out an entry.
	protected final function withFallbackMessage(
		/// if the popup must contain a raw unlocalized string then this parameter
		/// can provide it:
		optional description: string,
		optional description_loc_key: string
	) {
		if (description_loc_key != "") {
			this.message_fallback = GetLocStringByKey(description_loc_key);
		}
		else {
			this.message_fallback = description;
		}
	}
	
	function SUMD_displayMessage(message: string) {
		var duration: float = -1;

		if (message == "") {
			if (this.su_menu_message_fallback_cache != "") {
			message = this.su_menu_message_fallback_cache;
			}
		}

		if (message == this.su_menu_message_cache) {
			return;
		}

		this.su_menu_message_cache = message;

		if (message == "") {
			duration = 0;
		}

		theGame.GetGuiManager().ShowNotification(message, duration);
	}
	
	public function build()
	{
		
	}
	
	protected function dynamicDescription(
		menu: string,
		option: name,
		description: string,
		optional optionValue : string //Mrck Added
	): string {
		return description;
	}
}
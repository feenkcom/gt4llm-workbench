"
I am the target of the actions menu of an agent conversation: copy its id, copy its last answer, inspect its transcript file.

The menu is {{gtMethod:GtLAgentConversation>>#gtActionsDropdownFor:}}; its items are the `<gtAction>` methods of {{gtClass:GtLAgentConversation}} that name me as their target, so they appear in this menu and not as buttons of the inspector. An item is disabled while the conversation does not have what it copies or opens yet.
"
Class {
	#name : 'GtLAgentConversationActionTarget',
	#superclass : 'GtPhlowActionUniqueTarget',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

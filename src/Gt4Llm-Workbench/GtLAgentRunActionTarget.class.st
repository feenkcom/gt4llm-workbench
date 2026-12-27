"
I am the target of the actions menu of an agent run: copy its prompt, copy its last answer, inspect its events.

The menu is {{gtMethod:GtLAgentRun>>#gtActionsDropdownFor:}}; its items are the `<gtAction>` methods of {{gtClass:GtLAgentRun}} that name me as their target, so they appear in this menu and not as buttons of the inspector. An item is disabled while the run does not have what it copies or opens yet.
"
Class {
	#name : 'GtLAgentRunActionTarget',
	#superclass : 'GtPhlowActionUniqueTarget',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

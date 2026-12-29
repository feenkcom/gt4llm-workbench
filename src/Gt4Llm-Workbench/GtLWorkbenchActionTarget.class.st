"
I am the phlow action target of the workbench's actions menu.

Its items are New session, Continue a conversation, Stop all, Delete unused sessions, and the items of the workbench MCP tools and the workbench agent (serve the tools, open the agent, log it in). The menu is {{gtMethod:GtLWorkbench>>#gtActionsDropdownFor:}}, shown in the workbench's inspector and in the header of the Workbench tool ({{gtClass:GtLWorkbenchToolElement}}). The items are the `<gtAction>` methods of {{gtClass:GtLWorkbench}} that name me as their target, so another package adds an item by such a method. A refused item is disabled and says why.
"
Class {
	#name : 'GtLWorkbenchActionTarget',
	#superclass : 'GtPhlowActionUniqueTarget',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

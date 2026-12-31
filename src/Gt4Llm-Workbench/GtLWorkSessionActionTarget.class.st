"
I am the phlow action target of a work session's Actions menu ({{gtMethod:GtLWorkSession>>#gtActionsDropdownFor:}}).

A work session action that names me as its target (inspect the session or agent folder, copy the resume line, open the journal, open a playground on the image, cancel the running operation) is not in the inspector's toolbar: it is an item of the Actions menu, in its Inspection or Operation group. After those I add one item per kind of the workbench's registry whose menu group is in the Actions menu ({{gtMethod:GtLWorkSession>>#actionsMenuItems}}, built by {{gtMethod:GtLWorkSessionMenuItem>>#asPhlowAction}}): Agent, Worlds and Problems. A kind's group puts it in one menu, so no kind is in both this menu and the Lifecycle menu ({{gtClass:GtLWorkSessionLifecycleTarget}}).
"
Class {
	#name : 'GtLWorkSessionActionTarget',
	#superclass : 'GtPhlowActionUniqueTarget',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'actions' }
GtLWorkSessionActionTarget >> actionsForObject: aWorkSession do: aBlock [
	"The path of the actions menu (menuItemsForObject:fromTarget:)."

	super actionsForObject: aWorkSession do: aBlock.
	aWorkSession actionsMenuItems do: [ :each | aBlock value: each asPhlowAction ]
]

{ #category : 'accessing' }
GtLWorkSessionActionTarget >> actionsForObject: aWorkSession inContext: aPhlowContext do: aBlock [
	super
		actionsForObject: aWorkSession
		inContext: aPhlowContext
		do: aBlock.
	aWorkSession actionsMenuItems do: [ :each | aBlock value: each asPhlowAction ]
]

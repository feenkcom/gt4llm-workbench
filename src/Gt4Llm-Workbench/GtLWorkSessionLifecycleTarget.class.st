"
I am the phlow action target of a work session's Lifecycle menu ({{gtMethod:GtLWorkSession>>#gtLifecycleDropdownFor:}}).

I give one item per lifecycle kind of the workbench's registry ({{gtMethod:GtLWorkSession>>#lifecycleMenuItems}}): the kinds that start, stop, interrupt, update or remove the image and its installation, grouped as Image, Processes, Installation and Removal ({{gtMethod:GtLWorkSessionMenuItem class>>#menuGroups}}). Every lifecycle kind is listed, allowed now or not: a refused one is a disabled item with a few words why, such as needs Stopped ({{gtMethod:GtLWorkSessionMenuItem>>#shortRefusalReason}}); an allowed one has its plan as a submenu ({{gtClass:GtLWorkSessionActionPlanElement}}). A click does what {{gtMethod:GtLWorkSessionMenuItem>>#menuBehaviour}} says: it runs the item at once, runs it and opens its page (the code policy choice), or, when the label ends with …, pins the plan to be run from there. The other kinds are in the Actions menu ({{gtClass:GtLWorkSessionActionTarget}}).
"
Class {
	#name : 'GtLWorkSessionLifecycleTarget',
	#superclass : 'GtPhlowActionUniqueTarget',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLWorkSessionLifecycleTarget >> actionsForObject: aWorkSession do: aBlock [
	"The path of the Lifecycle menu (menuItemsForObject:fromTarget:)."

	super actionsForObject: aWorkSession do: aBlock.
	aWorkSession lifecycleMenuItems
		do: [ :each | aBlock value: (each asPhlowActionRequestedBy: 'lifecycle menu') ]
]

{ #category : 'accessing' }
GtLWorkSessionLifecycleTarget >> actionsForObject: aWorkSession inContext: aPhlowContext do: aBlock [
	super
		actionsForObject: aWorkSession
		inContext: aPhlowContext
		do: aBlock.
	aWorkSession lifecycleMenuItems
		do: [ :each | aBlock value: (each asPhlowActionRequestedBy: 'lifecycle menu') ]
]

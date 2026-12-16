"
I am the target of a work session's Lifecycle menu: one item per lifecycle kind of the workbench's registry, grouped as Image, Processes, Code, Installation and Removal (GtLWorkSessionAction class>>menuGroups). An item that shows its plan first ends with … and has a submenu with its plan; a refused one is disabled with a few words why: what it needs (needs Stopped) or the state it is refused in (not while Running) (GtLWorkSessionAction>>#asPhlowActionRequestedBy:).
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
	aWorkSession lifecycleActions
		do: [ :each | aBlock value: (each asPhlowActionRequestedBy: 'lifecycle menu') ]
]

{ #category : 'accessing' }
GtLWorkSessionLifecycleTarget >> actionsForObject: aWorkSession inContext: aPhlowContext do: aBlock [
	super
		actionsForObject: aWorkSession
		inContext: aPhlowContext
		do: aBlock.
	aWorkSession lifecycleActions
		do: [ :each | aBlock value: (each asPhlowActionRequestedBy: 'lifecycle menu') ]
]

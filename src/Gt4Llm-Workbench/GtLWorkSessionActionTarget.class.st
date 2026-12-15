"
I am the target of a work session's Actions menu: the work session's <gtAction> methods that name me (inspect a folder, copy the resume line, open the journal, a playground, cancel), then one item per registry kind that is not a lifecycle kind (GtLWorkSession>>#nonLifecycleActions), so that no kind is in both menus. Each kind's item is built by GtLWorkSessionAction>>#asPhlowActionRequestedBy:.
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
	aWorkSession nonLifecycleActions do: [ :each | aBlock value: each asPhlowAction ]
]

{ #category : 'accessing' }
GtLWorkSessionActionTarget >> actionsForObject: aWorkSession inContext: aPhlowContext do: aBlock [
	super
		actionsForObject: aWorkSession
		inContext: aPhlowContext
		do: aBlock.
	aWorkSession nonLifecycleActions do: [ :each | aBlock value: each asPhlowAction ]
]

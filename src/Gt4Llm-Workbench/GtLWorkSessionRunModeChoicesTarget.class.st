"
I am the phlow target of the dropdown beside a start button of the work session header: the same start in the other run mode ({{gtMethod:GtLWorkSession>>#otherRunModeMenuItemsOf:}}), each a menu item with its label, refusal and plan ({{gtMethod:GtLWorkSessionHeaderElement>>#newRunModesDropdownFor:}}).
"
Class {
	#name : 'GtLWorkSessionRunModeChoicesTarget',
	#superclass : 'GtPhlowActionTarget',
	#instVars : [
		'kindKey'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'instance creation' }
GtLWorkSessionRunModeChoicesTarget class >> kindKey: aKindKey [
	^ self new setKindKey: aKindKey
]

{ #category : 'accessing' }
GtLWorkSessionRunModeChoicesTarget >> actionsForObject: aWorkSession do: aBlock [
	"The items of my kind in the other run modes (GtLWorkSession>>#otherRunModeMenuItemsOf:), as the menu beside the header's button shows them."

	(aWorkSession otherRunModeMenuItemsOf: kindKey)
		do: [ :each | aBlock value: (each asPhlowActionRequestedBy: 'header') ]
]

{ #category : 'accessing' }
GtLWorkSessionRunModeChoicesTarget >> actionsForObject: aWorkSession inContext: aPhlowContext do: aBlock [
	self actionsForObject: aWorkSession do: aBlock
]

{ #category : 'initialization' }
GtLWorkSessionRunModeChoicesTarget >> setKindKey: aKindKey [
	kindKey := aKindKey
]

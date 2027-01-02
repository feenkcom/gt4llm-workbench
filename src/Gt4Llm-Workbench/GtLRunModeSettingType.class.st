"
I am the type of the setting Preferred run mode ({{gtMethod:GtLWorkbenchSettings class>>#runModeSettings}}): terminal or acp, never empty, stored as text. The Settings view offers the two as choices ({{gtClass:GtLChoiceSettingEditorElement}}).
"
Class {
	#name : 'GtLRunModeSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'private' }
GtLRunModeSettingType >> choices [
	"The run modes of an agent, by their choice in the form: terminal, acp and a client's."

	^ GtLAgentRunMode agentFormChoices collect: [ :each | each asString ]
]

{ #category : 'accessing' }
GtLRunModeSettingType >> editorElementClass [
	"The Settings view offers the run modes as choices, not as text."

	^ GtLChoiceSettingEditorElement
]

{ #category : 'converting' }
GtLRunModeSettingType >> jsonOf: aChoice [
	^ aChoice isSymbol ifTrue: [ aChoice asString ] ifFalse: [ aChoice ]
]

{ #category : 'accessing' }
GtLRunModeSettingType >> labelOfChoice: aChoice [
	"What the Settings view's toggle of aChoice says: the run mode's label, as the form and the Runs in row say it."

	^ (GtLAgentRunMode formChoiceClassAt: aChoice asSymbol) formLabel
]

{ #category : 'accessing' }
GtLRunModeSettingType >> name [
	^ 'run mode: ' , (' or ' join: self choices)
]

{ #category : 'private' }
GtLRunModeSettingType >> problemOfJson: anObject [
	"A settings.json without the key leaves the setting at its default, as for every other type; a value given must name a run mode, never empty."

	anObject ifNil: [ ^ nil ].
	anObject isString ifFalse: [ ^ 'not a text: ' , (' or ' join: self choices) ].
	^ (self choices includes: anObject trimBoth)
		ifTrue: [ nil ]
		ifFalse: [ 'no run mode ' , anObject trimBoth printString , ': '
				, (' or ' join: self choices) ]
]

{ #category : 'private' }
GtLRunModeSettingType >> textOf: aChoice [
	^ aChoice asString
]

{ #category : 'private' }
GtLRunModeSettingType >> valueFrom: aString [
	"An empty text is the default, as for the other settings."

	aString trimBoth isEmpty ifTrue: [ ^ nil ].
	(self problemOfJson: aString) ifNotNil: [ :aProblem | self error: aProblem ].
	^ aString trimBoth asSymbol
]

{ #category : 'private' }
GtLRunModeSettingType >> valueOfJson: anObject [
	"nil, the default, for a file without the key."

	^ anObject ifNotNil: [ anObject trimBoth asSymbol ]
]

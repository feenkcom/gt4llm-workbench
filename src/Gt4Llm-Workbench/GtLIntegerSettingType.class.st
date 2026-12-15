"
I am the type of a setting that is a whole number above 0, such as a port or a limit. I read the editor's text and refuse anything else with the reason.
"
Class {
	#name : 'GtLIntegerSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLIntegerSettingType >> name [
	^ 'whole number'
]

{ #category : 'parsing' }
GtLIntegerSettingType >> valueFrom: aString [
	| anInteger |
	anInteger := Integer readFrom: aString ifFail: [ nil ].
	(anInteger isNil or: [ anInteger < 1 ])
		ifTrue: [ self error: 'a whole number above 0' ].
	^ anInteger
]

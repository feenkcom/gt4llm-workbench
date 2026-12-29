"
I am the type of a setting that is a whole number above 0, such as a limit or a priority (a port is a {{gtClass:GtLPortSettingType}}); anything else is refused, typed or read from `settings.json`.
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

{ #category : 'converting' }
GtLIntegerSettingType >> problemOfJson: anObject [
	(anObject isNil or: [ anObject isInteger and: [ anObject >= 1 ] ])
		ifTrue: [ ^ nil ].
	^ 'not a whole number above 0'
]

{ #category : 'parsing' }
GtLIntegerSettingType >> valueFrom: aString [
	| anInteger |
	anInteger := Integer readFrom: aString ifFail: [ nil ].
	(anInteger isNil or: [ anInteger < 1 ])
		ifTrue: [ self error: 'a whole number above 0' ].
	^ anInteger
]

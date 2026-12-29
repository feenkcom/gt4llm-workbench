"
I am the type of a setting that is one port, a whole number from 1 to 65535, such as the port of the workbench MCP tools; anything else is refused, typed or read from `settings.json`.
"
Class {
	#name : 'GtLPortSettingType',
	#superclass : 'GtLIntegerSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLPortSettingType >> name [
	^ 'port'
]

{ #category : 'converting' }
GtLPortSettingType >> problemOfJson: anObject [
	(anObject isNil
		or: [ anObject isInteger and: [ anObject between: 1 and: 65535 ] ])
		ifTrue: [ ^ nil ].
	^ 'not a port from 1 to 65535'
]

{ #category : 'parsing' }
GtLPortSettingType >> valueFrom: aString [
	| aPort |
	aPort := Integer readFrom: aString ifFail: [ nil ].
	(aPort notNil and: [ (self problemOfJson: aPort) isNil ])
		ifFalse: [ self error: 'a port from 1 to 65535' ].
	^ aPort
]

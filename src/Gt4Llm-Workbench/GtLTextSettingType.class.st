"
I am the type of a text setting: any text, trimmed; an empty text means none.
"
Class {
	#name : 'GtLTextSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLTextSettingType >> name [
	^ 'text'
]

{ #category : 'converting' }
GtLTextSettingType >> problemOfJson: anObject [
	(anObject isNil or: [ anObject isString ]) ifTrue: [ ^ nil ].
	^ 'not a ' , self name
]

{ #category : 'parsing' }
GtLTextSettingType >> valueFrom: aString [
	^ aString trimBoth ifEmpty: [ nil ]
]

"
I am the type of a setting that is true or false: the typed text must be exactly true or false, and a file value that is neither is refused.
"
Class {
	#name : 'GtLBooleanSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLBooleanSettingType >> name [
	^ 'true or false'
]

{ #category : 'converting' }
GtLBooleanSettingType >> problemOfJson: anObject [
	(anObject isNil or: [ anObject == true or: [ anObject == false ] ])
		ifTrue: [ ^ nil ].
	^ 'not true or false'
]

{ #category : 'parsing' }
GtLBooleanSettingType >> valueFrom: aString [
	aString = 'true' ifTrue: [ ^ true ].
	aString = 'false' ifTrue: [ ^ false ].
	self error: 'true or false'
]

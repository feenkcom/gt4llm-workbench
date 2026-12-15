"
I am the type of a setting that is true or false. I read the editor's text: only 'true' or 'false', anything else is refused with the reason.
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

{ #category : 'parsing' }
GtLBooleanSettingType >> valueFrom: aString [
	aString = 'true' ifTrue: [ ^ true ].
	aString = 'false' ifTrue: [ ^ false ].
	self error: 'true or false'
]

"
I am the type of a text setting: any text, trimmed. An empty text means none (nil).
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

{ #category : 'parsing' }
GtLTextSettingType >> valueFrom: aString [
	^ aString trimBoth ifEmpty: [ nil ]
]

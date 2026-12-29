"
I am the type of a workbench setting: I read the text the user typed, give the text of a value and convert a value to and from its form in `settings.json`.

{{gtMethod:GtLSettingType>>#valueFrom:}} answers the value of a typed text, or signals an error whose text says what is expected; {{gtMethod:GtLSettingType>>#problemOfJson:}} says why a value read from the file is refused, and a refused value leaves the setting at its default. My subclasses are the types the settings of {{gtClass:GtLWorkbenchSettings}} use: durations, whole numbers, ports, true or false, texts and paths, port ranges, model ids, page titles and setup types.
"
Class {
	#name : 'GtLSettingType',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLSettingType >> editorElementClass [
	"The value cell of the Settings view for a setting of my type."

	^ GtLSettingEditorElement
]

{ #category : 'converting' }
GtLSettingType >> jsonKeyFor: aKey [
	^ aKey asString
]

{ #category : 'converting' }
GtLSettingType >> jsonOf: aValue [
	^ aValue
]

{ #category : 'accessing' }
GtLSettingType >> name [
	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLSettingType >> printOn: aStream [
	aStream nextPutAll: self name
]

{ #category : 'converting' }
GtLSettingType >> problemOfJson: anObject [
	"Why a value is refused, or nil: a value of settings.json, or one a writer gives (GtLWorkbench>>#problemOfSettings:). Every type refuses a value of a kind it does not take; a refused value of the file leaves the setting at its default."

	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLSettingType >> textOf: aValue [
	^ aValue asString
]

{ #category : 'parsing' }
GtLSettingType >> valueFrom: aString [
	"The value of the text the user typed; an error whose text says what is expected when the text is refused."

	^ self subclassResponsibility
]

{ #category : 'converting' }
GtLSettingType >> valueOfJson: anObject [
	^ anObject
]

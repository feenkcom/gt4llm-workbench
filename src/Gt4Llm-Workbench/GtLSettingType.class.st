"
I am the type of a workbench setting: I parse the text the user typed (signalling the reason when I refuse it), give the text of a value, and convert a value to and from its JSON form in settings.json. My subclasses are the types the settings use.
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
	"Why a value of settings.json is refused, or nil: a refused value leaves the setting at its default."

	^ nil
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

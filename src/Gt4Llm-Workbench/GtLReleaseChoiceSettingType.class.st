"
I am the type of the setting GT release of new agent images: latest, workbenchImage or a release tag, as text and in `settings.json`, a {{gtClass:GtLReleaseChoice}} in the image.

I refuse a tag that names no release (not of the shape v1.2.3) and one older than the oldest supported release, such as v0.0.0 of a GT that knows no release ({{gtMethod:GtLReleaseImageSource class>>#oldestSupportedTag}}), as a request does ({{gtMethod:GtLReleaseImageSource class>>#problemsOfTag:}}). An empty text, typed or in settings.json, is the default, latest; I never take the workbench setting itself, so the setting never follows itself ({{gtMethod:GtLWorkbenchSettings>>#releaseOfNewImages}}).
"
Class {
	#name : 'GtLReleaseChoiceSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'converting' }
GtLReleaseChoiceSettingType >> jsonOf: aReleaseChoice [
	^ aReleaseChoice ifNotNil: [ aReleaseChoice jsonValue ]
]

{ #category : 'accessing' }
GtLReleaseChoiceSettingType >> name [
	^ 'GT release: latest, workbenchImage or a tag'
]

{ #category : 'converting' }
GtLReleaseChoiceSettingType >> problemOfJson: anObject [
	anObject ifNil: [ ^ nil ].
	anObject isString
		ifFalse: [ ^ 'not a text: latest, workbenchImage or a release tag' ].
	anObject trimBoth ifEmpty: [ ^ nil ].
	^ (self problemsOf: (GtLReleaseChoice fromText: anObject))
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theProblems | theProblems first ]
]

{ #category : 'private' }
GtLReleaseChoiceSettingType >> problemsOf: aReleaseChoice [
	"The setting names a release: it cannot follow itself."

	aReleaseChoice followsTheSetting
		ifTrue: [ ^ #('the setting names latest, workbenchImage or a release tag; it cannot follow itself') ].
	^ aReleaseChoice isFixedTag
		ifTrue: [ GtLReleaseImageSource problemsOfTag: aReleaseChoice tag ]
		ifFalse: [ #() ]
]

{ #category : 'printing' }
GtLReleaseChoiceSettingType >> textOf: aReleaseChoice [
	^ aReleaseChoice jsonValue
]

{ #category : 'parsing' }
GtLReleaseChoiceSettingType >> valueFrom: aString [
	| aChoice |
	aString trimBoth ifEmpty: [ ^ nil ].
	aChoice := GtLReleaseChoice fromText: aString.
	(self problemsOf: aChoice)
		ifNotEmpty: [ :theProblems | self error: theProblems first ].
	^ aChoice
]

{ #category : 'converting' }
GtLReleaseChoiceSettingType >> valueOfJson: aString [
	"An empty text is the default, latest, as in the Settings view (valueFrom:)."

	aString ifNil: [ ^ nil ].
	aString trimBoth ifEmpty: [ ^ nil ].
	^ GtLReleaseChoice fromText: aString
]

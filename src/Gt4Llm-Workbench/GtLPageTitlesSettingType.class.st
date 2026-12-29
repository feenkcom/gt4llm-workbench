"
I am the type of a setting that lists Lepiter page titles, such as the skill pages of the workbench agent: one title per line when typed, a JSON array in `settings.json`.

An empty text is an empty list, so no page at all, not the default.
"
Class {
	#name : 'GtLPageTitlesSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'converting' }
GtLPageTitlesSettingType >> jsonOf: theTitles [
	"A list of titles, in their order, as a JSON array; any other value as it is, for problemOfJson: to refuse: a Dictionary or a Set has no order of titles."

	^ (theTitles isCollection
		and: [ theTitles isString not and: [ theTitles isSequenceable ] ])
		ifTrue: [ theTitles asArray ]
		ifFalse: [ theTitles ]
]

{ #category : 'accessing' }
GtLPageTitlesSettingType >> name [
	^ 'page titles'
]

{ #category : 'converting' }
GtLPageTitlesSettingType >> problemOfJson: anObject [
	^ (anObject isNil
		or: [ anObject isArray and: [ anObject allSatisfy: [ :each | each isString ] ] ])
		ifTrue: [ nil ]
		ifFalse: [ 'not a list of page titles' ]
]

{ #category : 'printing' }
GtLPageTitlesSettingType >> textOf: theTitles [
	^ String lf join: theTitles
]

{ #category : 'parsing' }
GtLPageTitlesSettingType >> valueFrom: aString [
	"One title per line; an empty text is no page at all, not the default."

	^ ((aString lines collect: [ :each | each trimBoth ])
		reject: [ :each | each isEmpty ]) asArray
]

{ #category : 'converting' }
GtLPageTitlesSettingType >> valueOfJson: anObject [
	^ anObject ifNotNil: [ :theTitles | theTitles asArray ]
]

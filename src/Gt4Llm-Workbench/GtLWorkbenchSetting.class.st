"
I am one setting of settings.json: the accessor of its value, its label, its description and its type (GtLSettingType), which gives its key in the file, its text and its JSON form. I parse the text the user typed and answer the reason when I refuse it, so a value that would break the workbench (a zero timeout, a negative port) never reaches the file. GtLWorkbenchSettings class>>#all lists every setting once.
"
Class {
	#name : 'GtLWorkbenchSetting',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'type',
		'description',
		'setupType',
		'referencePageTitle'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchSetting class >> key: aSelector label: aLabel type: aSettingType description: aDescription [
	^ self new
		setKey: aSelector
		label: aLabel
		type: aSettingType
		description: aDescription
]

{ #category : 'printing' }
GtLWorkbenchSetting >> defaultPhrase [
	^ (self valueTextIn: GtLWorkbenchSettings new)
		ifEmpty: [ 'the default (empty)' ]
		ifNotEmpty: [ :aText | 'the default ' , aText ]
]

{ #category : 'reading' }
GtLWorkbenchSetting >> defaultText [
	^ (self valueTextIn: GtLWorkbenchSettings new) ifEmpty: [ 'empty' ]
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> description [
	^ description
]

{ #category : 'printing' }
GtLWorkbenchSetting >> descriptionText [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: description;
				cr;
				cr;
				nextPutAll: 'Default: ';
				nextPutAll: self defaultText;
				cr;
				nextPutAll: 'Key in settings.json: ';
				nextPutAll: self jsonKey.
			referencePageTitle
				ifNotNil: [ :aTitle | 
					aStream
						cr;
						nextPutAll: 'See the page ';
						nextPutAll: aTitle ] ]
]

{ #category : 'initialization' }
GtLWorkbenchSetting >> forSetupType: aSetupTypeClass [
	"A setting of that setup type only, such as a Bedrock setting: the Settings view shows it only while the workbench offers the type."

	setupType := aSetupTypeClass
]

{ #category : 'views' }
GtLWorkbenchSetting >> gtDescriptionFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Description';
		priority: 1;
		question: 'What does this setting change, what is its default, and under which key is it in settings.json?';
		text: [ self descriptionText ]
]

{ #category : 'testing' }
GtLWorkbenchSetting >> isShownIn: aWorkbench [
	"A setting of one setup type shows only while the workbench offers that type; its value stays in settings.json."

	^ setupType isNil or: [ aWorkbench offersSetupTypeClass: setupType ]
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> jsonKey [
	^ type jsonKeyFor: key
]

{ #category : 'persistence' }
GtLWorkbenchSetting >> jsonValueIn: aSettings [
	^ type jsonOf: (self valueIn: aSettings)
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> key [
	^ key
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> label [
	^ label
]

{ #category : 'printing' }
GtLWorkbenchSetting >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		print: type;
		nextPut: $)
]

{ #category : 'persistence' }
GtLWorkbenchSetting >> read: aDictionary into: aSettings [
	"A value that the type refuses leaves the setting at its default; the settings keep the reason, which the Settings view shows."

	| aJson |
	aJson := aDictionary at: self jsonKey ifAbsent: [ nil ].
	(type problemOfJson: aJson)
		ifNotNil: [ :aProblem | 
			self value: nil in: aSettings.
			^ aSettings
				noteRefusedValueOf: key
				because: 'settings.json has ' , (NeoJSONWriter toString: aJson) , ', ' , aProblem , ': '
						, self defaultPhrase , ' is used and written at the next save' ].
	self value: (type valueOfJson: aJson) in: aSettings
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> referencePage [
	^ referencePageTitle
		ifNotNil: [ :aTitle | LeDatabasesRegistry defaultLogicalDatabase pageNamed: aTitle ifAbsent: [ nil ] ]
]

{ #category : 'initialization' }
GtLWorkbenchSetting >> referencePage: aTitle [
	referencePageTitle := aTitle
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> referencePageTitle [
	"The Lepiter page that tells more than my description, or nil."

	^ referencePageTitle
]

{ #category : 'writing' }
GtLWorkbenchSetting >> set: aString in: aSettings [
	"Answers the reason when aString is refused, else nil after setting it."

	| aValue |
	aValue := [ self valueFrom: aString trimBoth in: aSettings ]
			on: Error
			do: [ :anError | ^ label , ': ' , anError messageText ].
	self value: aValue in: aSettings.
	aSettings forgetRefusedValueOf: key.
	^ nil
]

{ #category : 'initialization' }
GtLWorkbenchSetting >> setKey: aSelector label: aLabel type: aSettingType description: aDescription [
	key := aSelector.
	label := aLabel.
	type := aSettingType.
	description := aDescription
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> setupType [
	^ setupType
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> type [
	^ type
]

{ #category : 'private' }
GtLWorkbenchSetting >> value: aValue in: aSettings [
	aSettings perform: key asMutator with: aValue
]

{ #category : 'private' }
GtLWorkbenchSetting >> valueFrom: aString [
	^ type valueFrom: aString
]

{ #category : 'private' }
GtLWorkbenchSetting >> valueFrom: aString in: aSettings [
	"The value aString gives, where aSettings has the value it replaces."

	^ self valueFrom: aString
]

{ #category : 'private' }
GtLWorkbenchSetting >> valueIn: aSettings [
	^ aSettings perform: key
]

{ #category : 'reading' }
GtLWorkbenchSetting >> valueTextIn: aSettings [
	^ (self valueIn: aSettings)
		ifNil: [ '' ]
		ifNotNil: [ :aValue | type textOf: aValue ]
]

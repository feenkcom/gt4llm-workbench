"
I am the declaration of one setting of `settings.json`: its key, group, label, description, type ({{gtClass:GtLSettingType}}) and default.

My default is a block of the settings, so a default can follow another setting (the save timeout is the image start timeout by default); a setting without a value has it ({{gtMethod:GtLWorkbenchSetting>>#defaultIn:}}). Such a default is written as null while I have no value of my own ({{gtMethod:GtLWorkbenchSetting>>#writtenJsonIn:}}), so it keeps following after a save. I set the value the user typed ({{gtMethod:GtLWorkbenchSetting>>#set:in:}}) and answer the reason when my type refuses it, so a value that would break the workbench (a zero timeout, a port range that is not two ports) never reaches the file; I read my value from the file and leave it at its default when my type refuses it, noting why in the settings file ({{gtMethod:GtLWorkbenchSetting>>#read:into:noting:}}). My type gives my key in the file, my text and my JSON form. A setting of one setup type, such as a Bedrock setting, shows only while the workbench offers that type ({{gtMethod:GtLWorkbenchSetting>>#isShownIn:}}); its value stays in the file. My Description view says what I change, my default and my key.

{{gtMethod:GtLWorkbenchSettings class>>#all}} lists every setting once; {{gtClass:GtLMcpPortRangeSetting}} and {{gtClass:GtLSetupTypesSetting}} are the settings with rules of their own.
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
		'referencePageTitle',
		'group',
		'default'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchSetting class >> key: aSelector group: aGroup label: aLabel type: aSettingType default: aBlock description: aDescription [
	^ (self
		key: aSelector
		group: aGroup
		label: aLabel
		type: aSettingType
		description: aDescription)
		setDefault: aBlock;
		yourself
]

{ #category : 'instance creation' }
GtLWorkbenchSetting class >> key: aSelector group: aGroup label: aLabel type: aSettingType description: aDescription [
	"A setting whose default is empty (nil)."

	^ self new
		setKey: aSelector
		group: aGroup
		label: aLabel
		type: aSettingType
		description: aDescription
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> defaultIn: aSettings [
	"My value while settings.json gives none; the block of my declaration may read the other settings (the save timeout follows the image start timeout)."

	^ default ifNotNil: [ :aBlock | aBlock cull: aSettings ]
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

{ #category : 'accessing' }
GtLWorkbenchSetting >> followsOtherSettings [
	"Whether my default is read from the other settings (the save timeout follows the image start timeout)"

	^ default notNil and: [ default numArgs > 0 ]
]

{ #category : 'initialization' }
GtLWorkbenchSetting >> forSetupType: aSetupTypeClass [
	"A setting of that setup type only, such as a Bedrock setting: the Settings view shows it only while the workbench offers the type."

	setupType := aSetupTypeClass
]

{ #category : 'accessing' }
GtLWorkbenchSetting >> group [
	"What I belong to: #ports, #times, #images, #agents or #logs."

	^ group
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
GtLWorkbenchSetting >> read: aDictionary into: aSettings noting: aSettingsFile [
	"A value that the type refuses leaves the setting at its default; the file keeps the reason, which the Settings view shows."

	| aJson |
	aJson := aDictionary at: self jsonKey ifAbsent: [ nil ].
	(type problemOfJson: aJson)
		ifNotNil: [ :aProblem | 
			^ aSettingsFile
				noteRefusedValueOf: key
				because: 'settings.json has ' , (GtLCanonicalJson lineOf: aJson) , ', ' , aProblem , ': '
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
	^ nil
]

{ #category : 'initialization' }
GtLWorkbenchSetting >> setDefault: aBlock [
	default := aBlock
]

{ #category : 'initialization' }
GtLWorkbenchSetting >> setKey: aSelector group: aGroup label: aLabel type: aSettingType description: aDescription [
	key := aSelector.
	group := aGroup.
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
	aSettings at: key put: aValue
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
	^ aSettings at: key
]

{ #category : 'reading' }
GtLWorkbenchSetting >> valueTextIn: aSettings [
	^ (self valueIn: aSettings)
		ifNil: [ '' ]
		ifNotNil: [ :aValue | type textOf: aValue ]
]

{ #category : 'persistence' }
GtLWorkbenchSetting >> writtenJsonIn: aSettings [
	"My value as settings.json keeps it: null while I have no value of my own and my default follows other settings, so that it keeps following them after a save; else my value, a default too"

	^ ((aSettings isSet: key) not and: [ self followsOtherSettings ])
		ifTrue: [ nil ]
		ifFalse: [ self jsonValueIn: aSettings ]
]

"
I am the AWS configuration of an agent home (~/.aws/config), read as far as Bedrock needs it.

I read the file's sections into profiles, the region of each (else the default profile's) and whether a profile logs in through SSO; credentials are never read. A Bedrock setup takes from me what neither it nor the workbench sets ({{gtMethod:GtLAwsConfiguration>>#bedrockSetupFor:}}): the profile ({{gtMethod:GtLAwsConfiguration>>#defaultProfileName}}: the only named one, else the first that logs in through SSO, else default), its region and, for an SSO profile, the command that refreshes its login (`aws sso login --profile <name>`). A missing or unreadable file has no profiles.

{{gtMethod:GtLAwsConfiguration class>>#in:}} reads the file of a home, and {{gtMethod:GtLWorkbench>>#awsConfiguration}} answers the one of the workbench's agent home. My Profiles view lists the profiles and the one a Bedrock session takes.
"
Class {
	#name : 'GtLAwsConfiguration',
	#superclass : 'Object',
	#instVars : [
		'sections'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAwsConfiguration class >> fromFile: aFile [
	^ self
		fromString: ([ aFile exists ifTrue: [ aFile contents ] ifFalse: [ '' ] ]
				on: Error
				do: [ :anError | '' ])
]

{ #category : 'instance creation' }
GtLAwsConfiguration class >> fromString: aString [
	^ self new setSections: (self sectionsIn: aString)
]

{ #category : 'instance creation' }
GtLAwsConfiguration class >> in: anAgentHome [
	^ self fromFile: anAgentHome / '.aws' / 'config'
]

{ #category : 'parsing' }
GtLAwsConfiguration class >> sectionNameOf: aHeader [
	"[ profile  x ] is profile x; [profile default] is default."

	| aName |
	aName := ' ' join: (aHeader substrings: ' ').
	^ aName = 'profile default' ifTrue: [ 'default' ] ifFalse: [ aName ]
]

{ #category : 'parsing' }
GtLAwsConfiguration class >> sectionsIn: aString [
	"The INI sections of an AWS configuration file: [default] (also written [profile default]), [profile name], [sso-session name], each with its key = value lines; indented lines belong to a nested value and are left out."

	| theSections aCurrent |
	theSections := OrderedDictionary new.
	(aString copyWithout: (Character value: 16rFEFF)) lines
		do: [ :aLine | 
			| aTrimmed |
			aTrimmed := aLine trimBoth.
			(aTrimmed isEmpty
				or: [ ('#;' includes: aTrimmed first) or: [ aLine first isSeparator ] ])
				ifFalse: [ (aTrimmed first = $[ and: [ aTrimmed last = $] ])
						ifTrue: [ aCurrent := theSections
									at: (self sectionNameOf: (aTrimmed copyFrom: 2 to: aTrimmed size - 1))
									ifAbsentPut: [ OrderedDictionary new ] ]
						ifFalse: [ | anIndex |
							anIndex := aTrimmed indexOf: $=.
							(aCurrent notNil and: [ anIndex > 1 ])
								ifTrue: [ aCurrent
										at: (aTrimmed copyFrom: 1 to: anIndex - 1) trimBoth asLowercase
										put: (aTrimmed copyFrom: anIndex + 1 to: aTrimmed size) trimBoth ] ] ] ].
	^ theSections
]

{ #category : 'converting' }
GtLAwsConfiguration >> bedrockSetupFor: aProfileNameOrNil [
	"The Bedrock values this configuration gives for the profile, or for its default profile when none is named."

	| aProfile |
	aProfile := aProfileNameOrNil ifNil: [ self defaultProfileName ].
	aProfile ifNil: [ ^ GtLBedrockClaudeSetup new ].
	^ GtLBedrockClaudeSetup new
		awsProfile: aProfile;
		awsRegion: (self regionOf: aProfile);
		authRefreshCommand: (self loginRefreshCommandFor: aProfile);
		yourself
]

{ #category : 'accessing' }
GtLAwsConfiguration >> defaultProfileName [
	"The profile a Bedrock session takes when none is set: the only named one, else the first that logs in through SSO, else default, else none."

	| theNamed |
	theNamed := self profileNames copyWithout: 'default'.
	theNamed size = 1 ifTrue: [ ^ theNamed first ].
	theNamed
		detect: [ :each | self isSsoProfile: each ]
		ifFound: [ :aName | ^ aName ].
	^ (self profileNames includes: 'default')
		ifTrue: [ 'default' ]
		ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLAwsConfiguration >> fileDescription [
	^ '<agent home>/.aws/config'
]

{ #category : 'views' }
GtLAwsConfiguration >> gtProfilesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Profiles';
		priority: 10;
		question: 'Which AWS profiles does this configuration have, with which region, which log in through SSO, and which does a Bedrock session take by default?';
		items: [ self profileNames ];
		column: 'Profile' text: [ :each | each ];
		column: 'Region'
			text: [ :each | (self regionOf: each) ifNil: [ '' ] ]
			width: 120;
		column: 'SSO'
			text: [ :each | (self isSsoProfile: each) ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 50;
		column: 'Default'
			text: [ :each | each = self defaultProfileName ifTrue: [ 'yes' ] ifFalse: [ '' ] ]
			width: 60
]

{ #category : 'testing' }
GtLAwsConfiguration >> isSsoProfile: aProfileName [
	| aSection |
	aSection := self sectionOf: aProfileName.
	^ (aSection includesKey: 'sso_session')
		or: [ aSection includesKey: 'sso_start_url' ]
]

{ #category : 'accessing' }
GtLAwsConfiguration >> loginRefreshCommandFor: aProfileName [
	aProfileName ifNil: [ ^ nil ].
	(self isSsoProfile: aProfileName) ifFalse: [ ^ nil ].
	^ 'aws sso login --profile ' , aProfileName
]

{ #category : 'accessing' }
GtLAwsConfiguration >> profileNames [
	"The named profiles, then default when the file has one."

	| theNames |
	theNames := (sections keys
			select: [ :each | each beginsWith: 'profile ' ]
			thenCollect: [ :each | (each allButFirst: 8) trimBoth ]) asOrderedCollection.
	(sections includesKey: 'default') ifTrue: [ theNames add: 'default' ].
	^ theNames asArray
]

{ #category : 'accessing' }
GtLAwsConfiguration >> regionOf: aProfileName [
	"The profile's region, else the default profile's."

	aProfileName ifNil: [ ^ nil ].
	^ (self sectionOf: aProfileName)
		at: 'region'
		ifAbsent: [ (self sectionOf: 'default') at: 'region' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLAwsConfiguration >> sectionOf: aProfileName [
	^ sections
		at: (aProfileName = 'default'
				ifTrue: [ 'default' ]
				ifFalse: [ 'profile ' , aProfileName ])
		ifAbsent: [ Dictionary new ]
]

{ #category : 'initialization' }
GtLAwsConfiguration >> setSections: aDictionary [
	sections := aDictionary
]

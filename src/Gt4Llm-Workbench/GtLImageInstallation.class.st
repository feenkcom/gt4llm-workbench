"
I am the GT installation a work session's image runs from: its folder with the image, the changes and the VM.

I know how the installation was made (build kind, origin, version, commit) and whether it is complete: {{gtMethod:GtLImageInstallation>>#isCompleteOn:}} is true once its image source finished filling the folder ({{gtMethod:GtLImageInstallation>>#beginProvisioning}} marks the start, so an interrupted copy or download reads as Incomplete) and its image and VM are there. `session.json` keeps me.

An installation the work session made is its own; one it only uses in place (an existing installation) is not owned ({{gtMethod:GtLImageInstallation>>#isOwnedByWorkSession}}), and Refresh and Update never replace it. {{gtMethod:GtLImageInstallation>>#liveClaimsWith:}} answers which processes still use me: the identity in my installation lock, or a VM the operating system shows running my image.
"
Class {
	#name : 'GtLImageInstallation',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'directory',
		'buildKind',
		'origin',
		'version',
		'owned',
		'commit',
		'provisioning',
		'provisionedAt'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageInstallation class >> fromDictionary: aDictionary in: aLayout [
	(aDictionary isNil or: [ (aDictionary at: 'path' ifAbsent: [ nil ]) isNil ])
		ifTrue: [ ^ nil ].
	^ self new
		directory: (aLayout fileAt: (aDictionary at: 'path'));
		buildKind: (aDictionary at: 'buildKind' ifAbsent: [ nil ]);
		origin: (aDictionary at: 'origin' ifAbsent: [ nil ]);
		version: (aDictionary at: 'version' ifAbsent: [ nil ]);
		commit: (aDictionary at: 'commit' ifAbsent: [ nil ]);
		owned: (aDictionary at: 'owned' ifAbsent: [ true ]);
		setProvisioning: (aDictionary at: 'provisioning' ifAbsent: [ nil ])
			at: (aDictionary at: 'provisionedAt' ifAbsent: [ nil ]);
		keepUnknownKeysOf: aDictionary;
		yourself
]

{ #category : 'accessing' }
GtLImageInstallation class >> lockFileName [
	"The workbench's installation lock (GtLInstallationLock) in an installation folder."

	^ 'workbench.lock'
]

{ #category : 'converting' }
GtLImageInstallation >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'provisioning' }
GtLImageInstallation >> beginProvisioning [
	"The core writes this fact before the image source fills the folder; an installation that has it is Incomplete until endProvisioningAt:."

	provisioning := #started.
	provisionedAt := nil
]

{ #category : 'accessing' }
GtLImageInstallation >> buildKind [
	^ buildKind
]

{ #category : 'accessing' }
GtLImageInstallation >> buildKind: aString [
	buildKind := aString
]

{ #category : 'accessing' }
GtLImageInstallation >> commit [
	^ commit
]

{ #category : 'accessing' }
GtLImageInstallation >> commit: aString [
	commit := aString
]

{ #category : 'accessing' }
GtLImageInstallation >> directory [
	^ directory
]

{ #category : 'accessing' }
GtLImageInstallation >> directory: aDirectory [
	directory := aDirectory
]

{ #category : 'provisioning' }
GtLImageInstallation >> endProvisioningAt: aDateAndTime [
	provisioning := #done.
	provisionedAt := aDateAndTime
]

{ #category : 'views' }
GtLImageInstallation >> gtInstallationFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Installation';
		priority: 5;
		question: 'Where is this GT installation, how was it made, which version is it, and is its provisioning done?';
		items: [ {'Folder' -> directory.
				'Image file' -> self imageFile.
				'Made by' -> buildKind.
				'Origin' -> origin.
				'Version' -> version.
				'Commit' -> commit.
				'Owned by the work session' -> self isOwnedByWorkSession.
				'Provisioned' -> self isProvisioned.
				'Provisioned at' -> provisionedAt} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLImageInstallation >> imageFile [
	"The .image of my folder, or nil while there is none (also while my folder is not made yet: a Create cancelled before its unpack)."

	directory isDirectory ifFalse: [ ^ nil ].
	^ (directory filesMatching: '*.image')
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theFiles | theFiles first ]
]

{ #category : 'accessing' }
GtLImageInstallation >> installationLock [
	^ GtLInstallationLock in: directory fileName: self class lockFileName
]

{ #category : 'testing' }
GtLImageInstallation >> isCompleteOn: aHost [
	"Provisioned, with its image and its VM where aHost, the host of the workbench system, lays it out."

	^ self isProvisioned
		and: [ directory exists
				and: [ self imageFile notNil and: [ (self vmExecutableOn: aHost) exists ] ] ]
]

{ #category : 'testing' }
GtLImageInstallation >> isOwnedByWorkSession [
	^ owned ifNil: [ true ]
]

{ #category : 'provisioning' }
GtLImageInstallation >> isProvisioned [
	"A descriptor written before provisioning was a fact has no provisioning key: its installation was complete when written."

	^ provisioning ~= #started
]

{ #category : 'testing' }
GtLImageInstallation >> liveClaimsWith: aProcessService [
	"May an image start from, or be copied from, this installation: a live identity in its workbench.lock, or a VM whose arguments name its .image, asked from the OS. Only for an operation's fresh precondition."

	| theClaims |
	theClaims := OrderedCollection new.
	self installationLock identity
		ifNotNil: [ :anIdentity | 
			(anIdentity isAliveIn: aProcessService)
				ifTrue: [ theClaims add: 'the installation lock' -> anIdentity ] ].
	(aProcessService imageProcessesNaming: self imageFile)
		do: [ :anIdentity | 
			(theClaims anySatisfy: [ :each | each value isSameProcessAs: anIdentity ])
				ifFalse: [ theClaims add: ('a VM running ' , self imageFile basename) -> anIdentity ] ].
	^ theClaims
]

{ #category : 'accessing' }
GtLImageInstallation >> origin [
	^ origin
]

{ #category : 'accessing' }
GtLImageInstallation >> origin: aString [
	origin := aString
]

{ #category : 'accessing' }
GtLImageInstallation >> owned: aBoolean [
	owned := aBoolean
]

{ #category : 'printing' }
GtLImageInstallation >> printOn: aStream [
	aStream
		nextPutAll: (buildKind ifNil: [ 'installation' ]);
		nextPutAll: ' ';
		nextPutAll: (version ifNil: [ '?' ]);
		nextPutAll: ' at ';
		nextPutAll: directory fullName.
	self isProvisioned ifFalse: [ aStream nextPutAll: ' (being provisioned)' ]
]

{ #category : 'initialization' }
GtLImageInstallation >> setProvisioning: aStringOrNil at: aTimeStringOrNil [
	provisioning := aStringOrNil ifNotNil: [ aStringOrNil asSymbol ].
	provisionedAt := aTimeStringOrNil
			ifNotNil: [ DateAndTime fromString: aTimeStringOrNil ]
]

{ #category : 'provisioning' }
GtLImageInstallation >> swapInto: aDirectory at: aDateAndTime [
	directory := aDirectory.
	self endProvisioningAt: aDateAndTime
]

{ #category : 'accessing' }
GtLImageInstallation >> version [
	^ version
]

{ #category : 'accessing' }
GtLImageInstallation >> version: aString [
	version := aString
]

{ #category : 'accessing' }
GtLImageInstallation >> vmExecutableOn: aHost [
	^ aHost layout vmExecutableIn: directory
]

{ #category : 'converting' }
GtLImageInstallation >> writtenDictionary [
	^ OrderedDictionary new
		at: 'path' put: directory fullName;
		at: 'buildKind' put: buildKind;
		at: 'origin' put: origin;
		at: 'version' put: version;
		at: 'commit' put: commit;
		at: 'owned' put: self isOwnedByWorkSession;
		at: 'provisioning' put: provisioning;
		at: 'provisionedAt'
			put: (provisionedAt ifNotNil: [ provisionedAt printString ]);
		yourself
]

"
I am the files of one GT installation: image, changes, the VM app. I know my build kind, origin and version and whether the work session owns me (an installation registered in place is never deleted).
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
		'provisionedAt',
		'replacedInstallation'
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

{ #category : 'accessing' }
GtLImageInstallation >> imageFile [
	^ (directory filesMatching: '*.image')
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theFiles | theFiles first ]
]

{ #category : 'accessing' }
GtLImageInstallation >> installationLock [
	^ GtLInstallationLock in: directory
]

{ #category : 'testing' }
GtLImageInstallation >> isComplete [
	^ self isProvisioned
		and: [ directory exists
				and: [ self imageFile notNil and: [ self vmExecutable exists ] ] ]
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
GtLImageInstallation >> liveClaimsWith: aProcessRunner [
	"May an image start from, or be copied from, this installation: a live identity in its workbench.lock, or a VM whose arguments name its .image, asked from the OS. Only for an operation's fresh precondition."

	| theClaims |
	theClaims := OrderedCollection new.
	self installationLock identity
		ifNotNil: [ :anIdentity | 
			(anIdentity isAliveIn: aProcessRunner)
				ifTrue: [ theClaims add: 'the installation lock' -> anIdentity ] ].
	(aProcessRunner imageProcessesNaming: self imageFile)
		do: [ :anIdentity | 
			(theClaims anySatisfy: [ :each | each value isSameAs: anIdentity ])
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

{ #category : 'provisioning' }
GtLImageInstallation >> persistedInstallation [
	^ replacedInstallation ifNil: [ self ]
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

{ #category : 'provisioning' }
GtLImageInstallation >> provisionedAt [
	^ provisionedAt
]

{ #category : 'provisioning' }
GtLImageInstallation >> replacing: anInstallation [
	"A refresh provisions me in image.new while the descriptor still names anInstallation: an interrupted refresh leaves the old image Stopped."

	replacedInstallation := anInstallation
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
	replacedInstallation := nil.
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
GtLImageInstallation >> vmExecutable [
	^ directory / 'GlamorousToolkit.app' / 'Contents' / 'MacOS'
		/ 'GlamorousToolkit-cli'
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

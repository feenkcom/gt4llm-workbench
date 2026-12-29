"
I am the lock file that keeps one image process per installation.

The one that spawns a VM on an installation takes me right after the spawn, exclusively, with the VM's identity (pid and start time) and the folder of whoever spawned it ({{gtMethod:GtLInstallationLock>>#acquireFor:owner:ifStale:}}); the caller says when an existing lock is stale, and the image controller takes over a lock whose identity is not alive. I am released only for that identity, once the VM's exit is confirmed ({{gtMethod:GtLInstallationLock>>#releaseFor:}}).

Two questions read me: whether a spawn may run on the installation, which any live lock refuses ({{gtMethod:GtLImageController>>#liveImageClaims}}), and which VM is the reader's, which I answer only when I name the reader's folder ({{gtMethod:GtLInstallationLock>>#namesOwner:}}). My file name is my creator's choice ({{gtMethod:GtLInstallationLock class>>#in:fileName:}}); the file is written through {{gtClass:GtLLockFile}}.
"
Class {
	#name : 'GtLInstallationLock',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'fileName'
	],
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLInstallationLock class >> in: anInstallationDirectory fileName: aName [
	"The lock aName, its creator's choice, in an installation folder."

	^ self new setDirectory: anInstallationDirectory fileName: aName
]

{ #category : 'writing' }
GtLInstallationLock >> acquireFor: aProcessIdentity owner: anOwnerFolder ifStale: aBlock [
	"Exclusive: answers false while another lock names an identity for which aBlock answers false (alive). anOwnerFolder is the folder of whoever spawned the image (the image controller's lockOwner), which ""which image is mine"" asks (namesOwner:)."

	^ self lock
		acquireWith: (OrderedDictionary new
				at: 'identity' put: aProcessIdentity asDictionary;
				at: 'owner' put: anOwnerFolder fullName;
				at: 'written' put: DateAndTime now printString;
				yourself)
		ifStale: [ :theContents | aBlock value: (self identityIn: theContents) ]
]

{ #category : 'reading' }
GtLInstallationLock >> contents [
	^ self lock contents
]

{ #category : 'accessing' }
GtLInstallationLock >> file [
	^ directory / fileName
]

{ #category : 'views' }
GtLInstallationLock >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 5;
		question: 'Is an image process of this installation locked, by which VM, and who spawned it?';
		items: [ self summaryRows ];
		column: 'Property'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'reading' }
GtLInstallationLock >> identity [
	^ self identityIn: self contents
]

{ #category : 'reading' }
GtLInstallationLock >> identityIn: theContents [
	^ theContents
		ifNotNil: [ GtLProcessIdentity
				fromDictionary: (theContents at: 'identity' ifAbsent: [ nil ]) ]
]

{ #category : 'accessing' }
GtLInstallationLock >> lock [
	^ GtLLockFile on: self file
]

{ #category : 'testing' }
GtLInstallationLock >> namesOwner: aFolder [
	^ aFolder notNil and: [ self ownerName = aFolder fullName ]
]

{ #category : 'reading' }
GtLInstallationLock >> ownerName [
	^ self contents
		ifNotNil: [ :aDictionary | aDictionary at: 'owner' ifAbsent: [ nil ] ]
]

{ #category : 'printing' }
GtLInstallationLock >> printOn: aStream [
	aStream
		nextPutAll: 'Installation lock ';
		print: self identity
]

{ #category : 'writing' }
GtLInstallationLock >> releaseFor: aProcessIdentity [
	"Only the lock of this identity goes: after its exit is confirmed."

	^ self lock
		deleteIf: [ :theContents | 
			(self identityIn: theContents)
				ifNil: [ false ]
				ifNotNil: [ :anIdentity | anIdentity isSameProcessAs: aProcessIdentity ] ]
]

{ #category : 'initialization' }
GtLInstallationLock >> setDirectory: aDirectory fileName: aName [
	directory := aDirectory.
	fileName := aName
]

{ #category : 'views' }
GtLInstallationLock >> summaryRows [
	"The rows of my Summary view, from one read of my file."

	| theContents |
	theContents := self contents.
	^ {'File' -> self file fullName.
		'Held' -> (theContents ifNil: [ 'no' ] ifNotNil: [ 'yes' ]).
		'VM'
			-> ((self identityIn: theContents)
					ifNil: [ '—' ]
					ifNotNil: [ :anIdentity | anIdentity printString ]).
		'Spawned by'
			-> (theContents
					ifNil: [ '—' ]
					ifNotNil: [ theContents at: 'owner' ifAbsent: [ '—' ] ]).
		'Written'
			-> (theContents
					ifNil: [ '—' ]
					ifNotNil: [ theContents at: 'written' ifAbsent: [ '—' ] ])}
]

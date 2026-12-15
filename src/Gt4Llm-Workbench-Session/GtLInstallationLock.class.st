"
I am <installation>/workbench.lock, the manager's file that keeps one image process per installation. The manager creates me exclusively right after it spawned a VM, with the VM's identity and the session folder, and removes me once the VM's exit is confirmed; a lock whose identity is dead is stale and is replaced after a check. ""May I spawn on this installation"" reads any live lock; ""which VM is mine"" reads me only when I name the reader's session folder.
"
Class {
	#name : 'GtLInstallationLock',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLInstallationLock class >> fileName [
	^ 'workbench.lock'
]

{ #category : 'instance creation' }
GtLInstallationLock class >> in: anInstallationDirectory [
	^ self new setDirectory: anInstallationDirectory
]

{ #category : 'writing' }
GtLInstallationLock >> acquireFor: aProcessIdentity sessionDirectory: aSessionDirectory ifStale: aBlock [
	"Exclusive: answers false while another lock names an identity for which aBlock answers false (alive)."

	^ self lock
		acquireWith: (OrderedDictionary new
				at: 'identity' put: aProcessIdentity asDictionary;
				at: 'sessionDirectory' put: aSessionDirectory fullName;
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
	^ directory / self class fileName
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
	^ GtLOwnedLock on: self file
]

{ #category : 'testing' }
GtLInstallationLock >> namesSessionDirectory: aDirectory [
	^ aDirectory notNil and: [ self sessionDirectoryName = aDirectory fullName ]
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
				ifNotNil: [ :anIdentity | anIdentity isSameAs: aProcessIdentity ] ]
]

{ #category : 'reading' }
GtLInstallationLock >> sessionDirectoryName [
	^ self contents
		ifNotNil: [ :aDictionary | aDictionary at: 'sessionDirectory' ifAbsent: [ nil ] ]
]

{ #category : 'initialization' }
GtLInstallationLock >> setDirectory: aDirectory [
	directory := aDirectory
]

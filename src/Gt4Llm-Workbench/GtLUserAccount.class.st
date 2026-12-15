"
I answer the home directory of the account the VM runs as, from the user database (getpwuid), never from the HOME variable: a copied, headless or CI manager image may run with another HOME, and an agent started with it stops at its first-run onboarding.
"
Class {
	#name : 'GtLUserAccount',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'private - ffi' }
GtLUserAccount class >> ffiLibrary [
	^ LibC
]

{ #category : 'private - ffi' }
GtLUserAccount class >> getpwuid: aUid [
	^ self ffiCall: #(void #* getpwuid #(uint32 aUid))
]

{ #category : 'private - ffi' }
GtLUserAccount class >> getuid [
	^ self ffiCall: #(uint32 getuid #())
]

{ #category : 'accessing' }
GtLUserAccount class >> homeDirectoryPath [
	"nil where the platform has no user database call (Windows: behind a strategy later); the agentHome setting is then needed."

	| anOffset anEntry aField |
	anOffset := self homeFieldOffset ifNil: [ ^ nil ].
	anEntry := self getpwuid: self getuid.
	anEntry isNull ifTrue: [ ^ nil ].
	aField := anEntry pointerAt: anOffset + 1.
	aField isNull ifTrue: [ ^ nil ].
	^ aField utf8StringFromCString
]

{ #category : 'private - ffi' }
GtLUserAccount class >> homeFieldOffset [
	"The byte offset of pw_dir in struct passwd: macOS has pw_change and pw_class before pw_gecos (offset 48, checked with ctypes on arm64); Linux glibc has neither (offset 32). Other platforms answer nil."

	Smalltalk os isMacOS ifTrue: [ ^ 48 ].
	Smalltalk os isUnix ifTrue: [ ^ 32 ].
	^ nil
]

"
I am the account the VM runs as: its home folder, its user name, and the name of its folder for files with secret values.

{{gtMethod:GtLAccountService>>#homePath}} reads the home from the user database (getpwuid), never from the HOME variable: a copied, headless or CI image may run with another HOME than the account's. The place of the home in the database's record differs by system (48 bytes in on macOS, 32 on Linux), so each host gives it; a system without it answers nil, and the caller chooses its fallback. The user name comes from the USER variable, else USERNAME; {{gtMethod:GtLAccountService>>#privateDirectoryName}} is the name of a folder in the temporary folder, one per account.
"
Class {
	#name : 'GtLAccountService',
	#superclass : 'GtLHostService',
	#instVars : [
		'passwordHomeOffset'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'private - ffi' }
GtLAccountService >> getpwuid: aUid [
	^ self ffiCall: #(void #* getpwuid #(uint32 aUid)) library: LibC
]

{ #category : 'private - ffi' }
GtLAccountService >> getuid [
	^ self ffiCall: #(uint32 getuid #()) library: LibC
]

{ #category : 'accessing' }
GtLAccountService >> homePath [
	"The home of the account from the user database, or nil."

	| anEntry aField |
	passwordHomeOffset ifNil: [ ^ nil ].
	anEntry := self getpwuid: self getuid.
	anEntry isNull ifTrue: [ ^ nil ].
	aField := anEntry pointerAt: passwordHomeOffset + 1.
	aField isNull ifTrue: [ ^ nil ].
	^ aField utf8StringFromCString
]

{ #category : 'accessing' }
GtLAccountService >> passwordHomeOffset: anIntegerOrNil [
	passwordHomeOffset := anIntegerOrNil
]

{ #category : 'accessing' }
GtLAccountService >> privateDirectoryName [
	"The name of the folder of files with secret values in the temporary folder, one per account."

	^ 'gtl-workbench-' , self userName
]

{ #category : 'accessing' }
GtLAccountService >> userName [
	^ Smalltalk os environment
		at: 'USER'
		ifAbsent: [ Smalltalk os environment at: 'USERNAME' ifAbsent: [ 'user' ] ]
]

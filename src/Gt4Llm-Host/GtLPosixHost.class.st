"
I am a POSIX system, macOS or Linux, with every capability built.

My shell is /bin/sh ({{gtClass:GtLPosixShell}}); processes and files go through LibC and the POSIX tools. My subclasses {{gtClass:GtLMacHost}} and {{gtClass:GtLLinuxHost}} give their own tools, installation layout, account database and case rule.
"
Class {
	#name : 'GtLPosixHost',
	#superclass : 'GtLHost',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'capabilities' }
GtLPosixHost >> capabilities [
	^ GtLHost capabilityLabels keys asSet
]

{ #category : 'programs' }
GtLPosixHost >> loginShellProgram [
	"SHELL, the account's login shell, when it is an absolute path; else /bin/sh."

	^ (Smalltalk os environment at: 'SHELL' ifAbsent: [ nil ])
		ifNotNil: [ :aShell | (self isAbsolutePath: aShell) ifTrue: [ aShell ] ifFalse: [ '/bin/sh' ] ]
		ifNil: [ '/bin/sh' ]
]

{ #category : 'services' }
GtLPosixHost >> newShell [
	^ GtLPosixShell new
]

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

{ #category : 'services' }
GtLPosixHost >> newShell [
	^ GtLPosixShell new
]

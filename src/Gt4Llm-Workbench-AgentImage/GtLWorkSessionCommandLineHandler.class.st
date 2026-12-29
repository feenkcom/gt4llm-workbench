"
I start an agent image whose workbench code is already in the image from the command line.

The command is `GlamorousToolkit-cli <image> gtWorkSession --descriptor=<session.json> [--<service>Port=<port>]`. I run its startup as the startup script does, but with the default heartbeat period ({{gtMethod:GtLAgentImageStartup class>>#runFromDescriptorFile:portOverrides:}}) and with the ports the options give for the services. An error is appended to logs/bootstrap-error.log of the session folder.
"
Class {
	#name : 'GtLWorkSessionCommandLineHandler',
	#superclass : 'CommandLineHandler',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLWorkSessionCommandLineHandler class >> commandName [
	^ 'gtWorkSession'
]

{ #category : 'accessing' }
GtLWorkSessionCommandLineHandler class >> description [
	^ 'Start the services of a work agent image from its descriptor: gtWorkSession --descriptor=<session.json> [--<service>Port=<port>]'
]

{ #category : 'activation' }
GtLWorkSessionCommandLineHandler >> activate [
	| aFile |
	aFile := (self optionAt: 'descriptor') asFileReference.
	[ GtLAgentImageStartup runFromDescriptorFile: aFile portOverrides: self portOverrides ]
		on: Error
		do: [ :anError | 
			(aFile parent / 'logs' / 'bootstrap-error.log') ensureCreateFile
				writeStreamDo: [ :aStream | 
					aStream
						setToEnd;
						nextPutAll: anError printString;
						lf ] ]
]

{ #category : 'accessing' }
GtLWorkSessionCommandLineHandler >> portOverrides [
	| aDictionary |
	aDictionary := Dictionary new.
	self arguments
		do: [ :each | 
			((each beginsWith: '--') and: [ each includesSubstring: 'Port=' ])
				ifTrue: [ aDictionary
						at: ((each allButFirst: 2) copyUpToSubstring: 'Port=')
						put: (each copyAfter: $=) asNumber ] ].
	^ aDictionary
]

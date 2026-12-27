"
I am the PharoLink server of an agent image's control channel, listening on the loopback interface (127.0.0.1) only.

PharoLink evaluates any code it is sent, so only this machine may reach me. I start as PharoLink's server does ({{gtMethod:GtLLoopbackPharoLinkServer>>#start}}), with the listening socket bound to that interface ({{gtMethod:GtLLoopbackPharoLinkServer>>#loopbackServerSocket}}); a port I cannot listen on is an error of my start, so the startup run can take another one.
"
Class {
	#name : 'GtLLoopbackPharoLinkServer',
	#superclass : 'PharoLinkServer',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'private' }
GtLLoopbackPharoLinkServer >> loopbackServerSocket [
	"The socket of LanguageLinkMsgPackUtils class>>#serverSocketOn:, listening on the loopback interface only."

	| aSocket |
	aSocket := Socket newTCP.
	aSocket
		setOption: 'TCP_NODELAY' value: 1;
		setOption: 'SO_SNDBUF' value: LanguageLinkMsgPackUtils socketBufferSize;
		setOption: 'SO_RCVBUF' value: LanguageLinkMsgPackUtils socketBufferSize.
	aSocket
		listenOn: listenPort
		backlogSize: LanguageLinkMsgPackUtils listenBacklogSize
		interface: #[127 0 0 1].
	aSocket isValid
		ifFalse: [ self error: 'cannot listen on 127.0.0.1:' , listenPort printString ].
	^ aSocket
]

{ #category : 'accessing' }
GtLLoopbackPharoLinkServer >> serverSocket [
	^ serverSocket
]

{ #category : 'start-stop' }
GtLLoopbackPharoLinkServer >> start [
	"PharoLinkServer>>#start, with the listening socket bound to 127.0.0.1 (loopbackServerSocket)."

	self ensureListenPort.
	serverSocket := self loopbackServerSocket.
	listenProcess := [ | aSocket |
		[ [ aSocket isNil and: [ serverSocket isValid ] ]
			whileTrue: [ aSocket := serverSocket waitForAcceptFor: 10 ].
		aSocket ifNotNil: [ self addConnection: (self newConnection: aSocket) ].
		aSocket := nil ] doWhileTrue: [ serverSocket isValid ] ]
			forkAt: Processor lowIOPriority
			named: 'PharoLinkServer listenProcess'
]

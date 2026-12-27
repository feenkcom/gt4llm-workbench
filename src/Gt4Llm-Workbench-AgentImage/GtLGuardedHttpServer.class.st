"
I am the HTTP server of an agent image's MCP service, guarded against other machines, taken ports and floods of connections.

- I listen on the loopback interface (127.0.0.1) only: the MCP server evaluates any code, and every URL written for it names this machine. Before I bind I check that no process holds my port on every interface ({{gtMethod:GtLGuardedHttpServer>>#checkThatNoProcessHoldsThePort}}), since on macOS my loopback bind would then succeed and take that process's local connections.
- I bind my socket in the process that starts me ({{gtMethod:GtLGuardedHttpServer>>#start}}): a taken port is an error my caller handles (the startup run then takes another port), not an unhandled error in my listener that would end a headless image.
- I keep at most {{gtMethod:GtLGuardedHttpServer class>>#connectionLimit}} connections: while a busy process starves my handlers, further connections are answered 503 and closed, so they cannot use up the image's external semaphores, whose exhaustion quits the image.
"
Class {
	#name : 'GtLGuardedHttpServer',
	#superclass : 'ZnManagingMultiThreadedServer',
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLGuardedHttpServer class >> connectionLimit [
	^ 16
]

{ #category : 'accessing' }
GtLGuardedHttpServer class >> loopbackAddress [
	^ #[127 0 0 1]
]

{ #category : 'instance creation' }
GtLGuardedHttpServer class >> onPort: aPort [
	^ self new
		port: aPort;
		bindingAddress: self loopbackAddress;
		maximumNumberOfConcurrentConnections: self connectionLimit;
		yourself
]

{ #category : 'private' }
GtLGuardedHttpServer >> bindServerSocket [
	self checkThatNoProcessHoldsThePort.
	super initializeServerSocket
]

{ #category : 'private' }
GtLGuardedHttpServer >> checkThatNoProcessHoldsThePort [
	"A process that holds my port on every interface leaves its loopback free on macOS, so my own bind there would succeed and take its local connections: a bind on every interface, closed at once, finds such a process first. Port 0 lets the system choose a free port."

	| aProbe |
	self port isZero ifTrue: [ ^ self ].
	aProbe := Socket newTCP.
	[ aProbe bindTo: SocketAddress zero port: self port ]
		ensure: [ aProbe destroy ]
]

{ #category : 'accessing' }
GtLGuardedHttpServer >> connectionCount [
	^ self lock critical: [ self connections size ]
]

{ #category : 'private' }
GtLGuardedHttpServer >> initializeServerSocket [
	"The socket start bound in its caller's process is kept; the listener binds again only after its socket became invalid."

	(serverSocket notNil and: [ serverSocket isValid ]) ifTrue: [ ^ self ].
	super initializeServerSocket
]

{ #category : 'starting' }
GtLGuardedHttpServer >> start [
	self bindServerSocket.
	super start
]

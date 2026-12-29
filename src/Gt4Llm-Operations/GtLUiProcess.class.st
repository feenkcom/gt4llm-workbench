"
I am the test whether the active process is GT's UI process: the process of the world's pulse loop, which Bloc marks, or Morphic's UI process ({{gtMethod:GtLUiProcess class>>#isTheActiveProcess}}).

The UI process must not block or wait for the file system, or GT freezes. So a wait there is refused ({{gtMethod:GtLWaitFailed class>>#refusalInTheActiveProcess}}), and what an element or a view asks again and again answers what was last read instead of reading a file ({{gtMethod:GtLWorkbenchLease>>#currentHolder}}, {{gtMethod:GtLAgentConversationStore>>#conversationsToSearch}}). A person's submit is the exception: it happens once, so it is admitted in place and its refusal shows at once.
"
Class {
	#name : 'GtLUiProcess',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'testing' }
GtLUiProcess class >> isTheActiveProcess [
	^ BlHostPulseLoopMarker isUIProcess
		or: [ Processor activeProcess == UIManager default uiProcess ]
]

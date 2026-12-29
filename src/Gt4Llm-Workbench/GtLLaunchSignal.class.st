"
I am the start or the end of an operation that launches an agent in the workbench's Beacon log: New conversation, Continue the conversation and Start and continue, so that the log shows the agents' launches apart from the other operations.

I am an operation signal ({{gtClass:GtLOperationSignal}}) that the workbench's Beacon emitter makes for the kinds newConversation, continueConversation and startAndContinue, those whose arguments are an agent launch ({{gtMethod:GtLWorkbenchBeaconLog>>#startEmitter}}, {{gtMethod:GtLWorkbenchBeaconExamples>>#startAndContinueIsALaunchSignal}}). A Create, which launches the agent after it made the work session, is logged as an operation signal.
"
Class {
	#name : 'GtLLaunchSignal',
	#superclass : 'GtLOperationSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}

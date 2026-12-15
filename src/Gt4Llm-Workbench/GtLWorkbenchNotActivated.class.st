"
I am signalled by the entry points of scripts (GtLWorkbenchActivation class>>#workbench and #activate:) when they answer no active workbench: the workbench is disabled in this image, is enabled only from its next start, is being disabled, this is a session image, or another live manager holds the root's lease. My messageText is the reason, which says what to do.
"
Class {
	#name : 'GtLWorkbenchNotActivated',
	#superclass : 'Error',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

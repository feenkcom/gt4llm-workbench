"
I am announced by a workbench when its categories changed: one added, renamed or removed, a work session moved, a category folded or unfolded.

I am a {{gtClass:GtLWorkbenchWorkSessionsChanged}}, so whoever follows the list of work sessions gets me too: the Sessions lists, which show the categories, rebuild on me. A subscriber that shows no categories subscribes to `GtLWorkbenchWorkSessionsChanged - GtLWorkbenchCategoriesChanged`, as the Start card ({{gtClass:GtLStartCardElement}}) and the Workbench tool ({{gtClass:GtLWorkbenchToolElement}}) do.
"
Class {
	#name : 'GtLWorkbenchCategoriesChanged',
	#superclass : 'GtLWorkbenchWorkSessionsChanged',
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

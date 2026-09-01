#!/usr/bin/env tclsh
package require Tk

# ============================================================
# Globals
# ============================================================
set inputMethod ""
array set adjacencyMatrix {}
set vertexCount 0
set graphType "directed"

# Pick the right Python interpreter for the platform. Windows installs
# usually expose "python", while most Linux/macOS setups only have
# "python3" on PATH.
if {$tcl_platform(platform) eq "windows"} {
    set pythonCmd "python"
} else {
    set pythonCmd "python3"
}

# ============================================================
# Build adjacency matrix
# ============================================================
proc build_matrix {n} {
    global adjacencyMatrix matrix
    array unset adjacencyMatrix

    for {set i 0} {$i < $n} {incr i} {
        for {set j 0} {$j < $n} {incr j} {
            set val $matrix($i,$j)
            if {$val eq "n"} {
                set adjacencyMatrix($i,$j) 9999
            } elseif {$val eq ""} {
                set adjacencyMatrix($i,$j) 0
            } else {
                set adjacencyMatrix($i,$j) $val
            }
        }
    }
}

# ============================================================
# Update symmetric entry (for undirected graphs)
# ============================================================
proc update_entry {i j val} {
    global graphType matrix
    if {$graphType eq "undirected" && $i != $j} {
        set matrix($j,$i) $val
    }
    return 1
}

# ============================================================
# Run Dijkstra for Direct Graph Entry
# ============================================================
proc run_dijkstra_direct {} {
    global adjacencyMatrix vertexCount inputMethod matrix graphType

    if {$inputMethod ne "direct"} {
        tk_messageBox -message "Run Dijkstra is only available for Direct Graph Entry" -title "Info"
        return
    }

    if {$vertexCount <= 0} {
        tk_messageBox -message "Please enter number of vertices!" -title "Error"
        return
    }

    build_matrix $vertexCount

    set data ""
    for {set i 0} {$i < $vertexCount} {incr i} {
        set row {}
        for {set j 0} {$j < $vertexCount} {incr j} {
            lappend row $adjacencyMatrix($i,$j)
        }
        append data "[join $row ,];"
    }

    if {[winfo exists .result]} { destroy .result }

    toplevel .result
    wm title .result "Dijkstra Output Results"
    wm geometry .result 900x600

    frame .result.top
    pack .result.top -fill both -expand 1

    label .result.top.lbl -text "Dijkstra Output Results" -font {"Times New Roman" 14 bold}
    pack .result.top.lbl -pady 5

    frame .result.top.textframe
    pack .result.top.textframe -fill both -expand 1

    scrollbar .result.top.textframe.ys -orient vertical
    scrollbar .result.top.textframe.xs -orient horizontal

    text .result.top.textframe.txt -width 80 -height 30 -font {"Times New Roman" 12} -wrap none \
        -yscrollcommand ".result.top.textframe.ys set" -xscrollcommand ".result.top.textframe.xs set"

    .result.top.textframe.ys configure -command ".result.top.textframe.txt yview"
    .result.top.textframe.xs configure -command ".result.top.textframe.txt xview"

    grid .result.top.textframe.txt -row 0 -column 0 -sticky news
    grid .result.top.textframe.ys -row 0 -column 1 -sticky ns
    grid .result.top.textframe.xs -row 1 -column 0 -sticky ew

    grid rowconfigure .result.top.textframe 0 -weight 1
    grid columnconfigure .result.top.textframe 0 -weight 1

    .result.top.textframe.txt insert end "Running Dijkstra...\n\n"
    update

    catch {
        set result [exec $pythonCmd draw_graph_direct.py $data]
        .result.top.textframe.txt insert end $result
    } err

    if {$err ne ""} {
        .result.top.textframe.txt insert end "\nError: $err\n"
    }

    exec $pythonCmd draw_graph.py $data &
}

# ============================================================
# Direct Graph Input
# ============================================================
proc direct_graph_input {} {
    if {[winfo exists .process]} { destroy .process }

    frame .process
    pack .process -side top -expand true -pady 20

    # -------------------------------
    # Graph Type Selection
    # -------------------------------
    label .process.gtLabel -text "Graph Type:" -font {"Times New Roman" 13 bold}
    radiobutton .process.direct -text "Undirected" -variable graphType -value "directed" -font {"Times New Roman" 12}
    radiobutton .process.undirect -text "Directed" -variable graphType -value "undirected" -font {"Times New Roman" 12}

    label .process.lbl -text "Enter number of vertices:" -font {"Times New Roman" 14 bold}
    entry .process.vertices -width 5 -textvariable ::vertexCount -font {"Times New Roman" 12} -justify center

    # Button to generate matrix
    button .process.next -text "Generate Matrix" -font {"Times New Roman" 14 bold} \
        -command {if {$::vertexCount > 0} {create_matrix $::vertexCount}}

    pack .process.gtLabel .process.direct .process.undirect -side top -pady 4
    pack .process.lbl .process.vertices .process.next -side top -pady 8
}

# ============================================================
# Create adjacency matrix input UI
# ============================================================
proc create_matrix {n} {
    global matrix graphType vertexCount

    # -------------------------------
    # Hide the initial input widgets
    # -------------------------------
    pack forget .process.gtLabel
    pack forget .process.direct
    pack forget .process.undirect
    pack forget .process.lbl
    pack forget .process.vertices
    pack forget .process.next

    # -------------------------------
    # Create matrix and rules
    # -------------------------------
    if {[winfo exists .process.center]} { destroy .process.center }

    frame .process.center
    pack .process.center -side top -expand true

    # Matrix title
    if {$::graphType eq "Undirected"} {
        label .process.center.title -text "Directed Graph - Enter Weights" \
            -font {"Times New Roman" 14 bold} -fg black
    } else {
        label .process.center.title -text "Undirected Graph - Enter Weights" \
            -font {"Times New Roman" 14 bold} -fg black
    }
    pack .process.center.title -pady 5

    # Matrix grid
    frame .process.center.grid
    pack .process.center.grid -side left -padx 20

    label .process.center.spacer -text ""
    pack .process.center.spacer -pady 10

    # Column headers
    for {set j 0} {$j < $n} {incr j} {
        set colLabel [format %c [expr {65+$j}]]
        label .process.center.grid.col$j -text $colLabel -width 5 -anchor center -font {"Times New Roman" 12 bold}
        grid .process.center.grid.col$j -row 0 -column [expr {$j+1}]
    }

    # Matrix entry fields
    for {set i 0} {$i < $n} {incr i} {
        set rowLabel [format %c [expr {65+$i}]]
        label .process.center.grid.row$i -text $rowLabel -width 5 -anchor center -font {"Times New Roman" 12 bold}
        grid .process.center.grid.row$i -row [expr {$i+1}] -column 0

        for {set j 0} {$j < $n} {incr j} {
            if {$i == $j} {
                set ::matrix($i,$j) 0
                entry .process.center.grid.e$i$j -width 6 -justify center \
                    -textvariable ::matrix($i,$j) -font {"Times New Roman" 12} -state readonly
            } else {
                set ::matrix($i,$j) n
                entry .process.center.grid.e$i$j -width 6 -justify center \
                    -textvariable ::matrix($i,$j) -font {"Times New Roman" 12} \
                    -validate key -vcmd [list update_entry $i $j %P]
            }
            grid .process.center.grid.e$i$j -row [expr {$i+1}] -column [expr {$j+1}] -padx 3 -pady 3
        }
    }

    # Rules Section (appears to the right)
    frame .process.center.rules
    pack .process.center.rules -side right -padx 20 -pady 10

    # Section 1: General Instructions
    frame .process.center.rules.section1 -relief solid -borderwidth 2 -padx 10 -pady 5
    pack .process.center.rules.section1 -pady 5 -fill x
    label .process.center.rules.section1.lbl -text "General Instructions:" -font {"Times New Roman" 11 bold}
    label .process.center.rules.section1.r1 -text "1. For no connection = Enter 'n' (infinity)" -font {"Times New Roman" 12}
    label .process.center.rules.section1.r2 -text "2. If vertex present = Enter weight of vertex" -font {"Times New Roman" 12}
    label .process.center.rules.section1.r3 -text "3. For no weight mentioned = Use '1' as weight" -font {"Times New Roman" 12}
    label .process.center.rules.section1.r4 -text "4. Self loops predefined as zeros in diagonal matrix" -font {"Times New Roman" 12}
    pack .process.center.rules.section1.lbl \
         .process.center.rules.section1.r1 \
         .process.center.rules.section1.r2 \
         .process.center.rules.section1.r3 \
         .process.center.rules.section1.r4 -pady 2

    # Section 2: Undirected Instructions
    frame .process.center.rules.section2 -relief solid -borderwidth 2 -padx 10 -pady 5
    pack .process.center.rules.section2 -pady 5 -fill x
    label .process.center.rules.section2.lbl -text "Undirected Instructions:" -font {"Times New Roman" 11 bold}
    label .process.center.rules.section2.r1 -text "Enter Both ways\n e.g., A => B = 3 also B => A = 3" -font {"Times New Roman" 12}
    pack .process.center.rules.section2.lbl .process.center.rules.section2.r1 -pady 2

    # Section 3: Directed Instructions
    frame .process.center.rules.section3 -relief solid -borderwidth 2 -padx 10 -pady 5
    pack .process.center.rules.section3 -pady 5 -fill x
    label .process.center.rules.section3.lbl -text "Directed Instructions:" -font {"Times New Roman" 11 bold}
    label .process.center.rules.section3.r1 -text "Enter only one way\n e.g., A => B = 3 don't give B => A = 3" -font {"Times New Roman" 12}
    pack .process.center.rules.section3.lbl .process.center.rules.section3.r1 -pady 2

    # Enable Dijkstra button
    if {[winfo exists .run.matrixBtn]} { .run.matrixBtn configure -state normal }
}

# ============================================================
# Netlist Input (scrollable, fixed)
# ============================================================
proc netlist_input {} {
    if {[winfo exists .process]} { destroy .process }

    frame .process
    pack .process -side top -expand true -fill both -pady 20

    # --- Select Netlist File ---
    set types {{{Verilog Files} {.v}} {{All Files} *}}
    set filename [tk_getOpenFile -filetypes $types]

    if {$filename ne ""} {
        set ::selectedNetlist $filename
        set shortname [file tail $filename]

        label .process.lbl -text "Selected Netlist File: $shortname" \
            -font {"Times New Roman" 13 bold} -justify center
        pack .process.lbl -side top -pady 10

        # --- Source Node Entry ---
        frame .process.source
        pack .process.source -side top -pady 10 -fill x

        frame .process.source.right
        pack .process.source.right -side right -padx 80 -anchor e

        label .process.source.right.lbl -text "Select the Source Node" \
            -font {"Times New Roman" 13 bold} -justify center
        pack .process.source.right.lbl -side top -anchor center -pady 5

        entry .process.source.right.entry -width 30 -font {"Times New Roman" 12} -justify center \
            -textvariable ::sourceNode
        pack .process.source.right.entry -side top -anchor center -pady 5

        set ::sourceNode ""

        # --- Output Section ---
        frame .process.output
        pack .process.output -side top -expand true -fill both -pady 10

        frame .process.output.labels
        pack .process.output.labels -side top -fill x -pady 5

        frame .process.output.labels.left
        pack .process.output.labels.left -side left -expand true -fill both
        label .process.output.labels.left.lbl -text "Extracted Information" \
            -font {"Times New Roman" 13 bold} -justify center
        pack .process.output.labels.left.lbl -side top -anchor center

        frame .process.output.labels.right
        pack .process.output.labels.right -side left -expand true -fill both
        label .process.output.labels.right.lbl -text "Dijkstra's Results" \
            -font {"Times New Roman" 13 bold} -justify center
        pack .process.output.labels.right.lbl -side top -anchor center

        # --- Text Boxes ---
        frame .process.output.texts
        pack .process.output.texts -side top -expand true -fill both -pady 5

        # Left text box
        frame .process.output.texts.left
        pack .process.output.texts.left -side left -expand true -fill both -padx 20

        scrollbar .process.output.texts.left.ys -orient vertical
        text .process.output.texts.left.txt -width 45 -height 15 -wrap none \
            -font {"Times New Roman" 12} \
            -yscrollcommand ".process.output.texts.left.ys set" -state disabled
        .process.output.texts.left.ys configure -command ".process.output.texts.left.txt yview"
        pack .process.output.texts.left.txt -side left -expand true -fill both
        pack .process.output.texts.left.ys -side right -fill y

        # Right text box
        frame .process.output.texts.right
        pack .process.output.texts.right -side left -expand true -fill both -padx 20

        scrollbar .process.output.texts.right.ys -orient vertical
        text .process.output.texts.right.txt -width 45 -height 15 -wrap none \
            -font {"Times New Roman" 12} \
            -yscrollcommand ".process.output.texts.right.ys set"
        .process.output.texts.right.ys configure -command ".process.output.texts.right.txt yview"
        pack .process.output.texts.right.txt -side left -expand true -fill both
        pack .process.output.texts.right.ys -side right -fill y

        # Enable extract button
        if {[winfo exists .run.extract]} { .run.extract configure -state normal }
    }
}

# ============================================================
# Input Choice
# ============================================================
proc choose_method {} {
    global inputMethod

    if {[winfo exists .process]} { destroy .process }

    # Hide all buttons first
    if {[winfo exists .run.extract]} { pack forget .run.extract }
    if {[winfo exists .run.matrixBtn]} { pack forget .run.matrixBtn }
    if {[winfo exists .run.netlistBtn]} { pack forget .run.netlistBtn }

    if {$inputMethod eq "direct"} {
        direct_graph_input
        if {[winfo exists .run.matrixBtn]} {
            .run.matrixBtn configure -state normal
            pack .run.matrixBtn -side top -pady 5
        }
    } elseif {$inputMethod eq "netlist"} {
        netlist_input
        if {[winfo exists .run.extract]} {
            .run.extract configure -state normal
            pack .run.extract -side top -pady 5
        }
        if {[winfo exists .run.netlistBtn]} {
            .run.netlistBtn configure -state normal
            pack .run.netlistBtn -side top -pady 5
        }
    } else {
        tk_messageBox -message "Please select an input method." -title "Error"
    }
}

# ============================================================
# Main Window
# ============================================================
wm title . "Dijkstra's Algorithm Calculator"
wm geometry . 1200x800

labelframe .choice -text "Select Input Method" -padx 10 -pady 10 \
    -font {"Times New Roman" 14 bold} -labelanchor n
pack .choice -side top -fill x -pady 15

radiobutton .choice.direct -text "Direct Graph Entry" -variable inputMethod -value "direct" -font {"Times New Roman" 12}
radiobutton .choice.netlist -text "Netlist (.v) File" -variable inputMethod -value "netlist" -font {"Times New Roman" 12}

button .choice.proceed -text "Proceed" -command choose_method -font {"Times New Roman" 14 bold}

pack .choice.direct .choice.netlist -anchor center
pack .choice.proceed -pady 10

# ============================================================
# Extract Information From Netlist (.v)
# ============================================================
proc extract_netlist_info {} {
    global selectedNetlist

    if {![info exists selectedNetlist] || $selectedNetlist eq ""} {
        tk_messageBox -message "Please select a .v netlist file first!" -title "Error"
        return
    }

    catch {
    set result [exec $pythonCmd process1_verilog_parser.py $selectedNetlist]
    .process.output.texts.left.txt configure -state normal
    .process.output.texts.left.txt delete 1.0 end
    .process.output.texts.left.txt insert end $result
    .process.output.texts.left.txt configure -state disabled
} err

    if {$err ne ""} {
        .process.output.texts.left.txt insert end "\nError: $err\n"
    }
}

# ============================================================
# Run Dijkstra's Algorithm From Extracted Data (Fixed Order)
# ============================================================
proc run_dijkstra_netlist {} {
    global selectedNetlist sourceNode

    if {![info exists selectedNetlist] || $selectedNetlist eq ""} {
        tk_messageBox -message "Please select a .v netlist file first!" -title "Error"
        return
    }

    if {$sourceNode eq ""} {
        set sourceNode "hub_node"
    }

    # --- Step 1: Run Dijkstra and get textual output ---
    catch {
        set result [exec $pythonCmd process2_verilog_parser.py $selectedNetlist $sourceNode]
        .process.output.texts.right.txt delete 1.0 end
        .process.output.texts.right.txt insert end $result
        update
    } err

    if {$err ne ""} {
        .process.output.texts.right.txt insert end "\nError: $err\n"
        return
    }

# --- Step 2: Launch Graph Window (Windows-safe non-blocking) ---
catch {
    if {$::tcl_platform(platform) eq "windows"} {
        exec cmd /c start "" pythonw draw_graph_netlist.py
    } else {
        exec $pythonCmd draw_graph_netlist.py &
    }
} err2

    if {$err2 ne ""} {
        .process.output.texts.right.txt insert end "\nError launching graph: $err2\n"
    }
}

# ============================================================
# Run buttons section
# ============================================================
frame .run
pack .run -side bottom -pady 20

# Button for netlist process
button .run.extract -text "Extract Information From (.v) Netlist" \
    -font {"Times New Roman" 14 bold} -state disabled -command {extract_netlist_info}

# Button for direct entry Dijkstra
button .run.matrixBtn -text "Run Dijkstra's Algorithm (Matrix)" \
    -font {"Times New Roman" 14 bold} -state disabled -command {run_dijkstra_direct}

# Button for netlist Dijkstra
button .run.netlistBtn -text "Run Dijkstra's Algorithm (Netlist)" \
    -font {"Times New Roman" 14 bold} -state disabled -command {run_dijkstra_netlist}
############################################
# Set up Environment
############################################
if { $argc != 1 } {
    puts "Error: Provide source files file"
    exit 1
}
set source_files_file [lindex $argv 0]
set source_files [list]
set fp [open $source_files_file r]
while {[gets $fp line] >= 0} {
   lappend source_files $line
}
close $fp

# Get environment variables
if {[info exists ::env(SYNTH_INCLUDE_DIRS)]} {
    set include_dirs $::env(SYNTH_INCLUDE_DIRS) 
} else {
    puts "Warning: SYNTH_INCLUDE_DIRS environment variable not set"
}

if {[info exists ::env(SYNTH_DEFINES)]} {
    set defines $::env(SYNTH_DEFINES)
} else {
    puts "Warning: SYNTH_DEFINES environment variable not set"
}

set project_name $::env(PROJECT_NAME)
set waveform_file $::env(WAVEFORM_FILE)
set top_module $::env(TOP_MODULE)
set tb_file $::env(TB_FILE)
set tb_module $::env(TB_MODULE)

# set constrains_file $::env(SYNTH_CONSTRAINTS_FILE)


############################################
# Load Source Files, Include Directories, Defines and Constraints
############################################

############################################
# Create Project
############################################
create_project -force $project_name ./$project_name

############################################
# Load Source Files, Include Directories, Defines and Constraints
############################################

# 1. FILTRAR DUPLICADAS (Abordagem segura por dicionário de nomes)
set arquivos_filtrados [list]
set nomes_vistos [dict create]

foreach f $source_files {
    set nome_f [file tail $f]
    if {![dict exists $nomes_vistos $nome_f]} {
        lappend arquivos_filtrados $f
        dict set nomes_vistos $nome_f 1
    } else {
        puts "Info TCL: Ignorando cópia duplicada do arquivo: $nome_f"
    }
}

add_files {*}$arquivos_filtrados
add_files -fileset sim_1 $tb_file

# 2. INJEÇÃO FORÇADA DAS PASTAS OMITIDAS (Sintaxe limpa para corrigir a cor azul)
set caminho_rtl [file normalize $::env(IMPL_RTL_DIR)]
set raiz_projeto [file dirname $caminho_rtl]

# Mapeia as subpastas críticas de hardware sem quebrar o Highlight do editor
# Mapeia as subpastas críticas reais onde o hardware da Intel, ferramentas e protocolos estão guardados
set pastas_criticas [list \
    [file join $raiz_projeto "rtl" "vendor" "aib-phy-hardware" "v2.0" "rev1" "dv" "interface"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-phy-hardware" "v2.0" "rev1" "rtl"] \
    [file join $raiz_projeto "rtl" "axi4_aib_tools" "rtl"] \
    [file join $raiz_projeto "rtl" "axi4_aib_tools" "rtl" "interfaces"] \
    [file join $raiz_projeto "rtl" "axi4_aib_tools" "rtl" "axi_mm"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-protocols" "axi4-mm" "rtl"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-protocols" "axi4-mm" "axi_mm_multi"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-protocols" "axi4-mm" "full_examples" "common"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-protocols" "llink" "rtl"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-protocols" "common" "rtl"] \
    [file join $raiz_projeto "rtl" "vendor" "aib-phy-hardware" "v2.0" "rev1" "dv" "emib"] 
]

foreach pasta $pastas_criticas {
    if {[file exists $pasta]} {
        set arquivos_v [glob -nocomplain -directory $pasta "*.v"]
        set arquivos_sv [glob -nocomplain -directory $pasta "*.sv"]
        set todos_arquivos [concat $arquivos_v $arquivos_sv]
        
        foreach f $todos_arquivos {
            set nome_f [file tail $f]
            if {![dict exists $nomes_vistos $nome_f]} {
                add_files $f
                dict set nomes_vistos $nome_f 1
                puts "Info TCL: Arquivo essencial injetado: $nome_f"
            }
        }
    }
}

# 3. FORÇAR SYSTEMVERILOG GLOBALMENTE
set all_hd_files [get_files -filter {FILE_TYPE == "Verilog" || FILE_TYPE == "SystemVerilog"}]
if { [llength $all_hd_files] > 0 } {
    set_property file_type SystemVerilog $all_hd_files
    puts "Info TCL: Forçado tipo SystemVerilog para [llength $all_hd_files] arquivos."
}

# Configura diretórios de Include e Macros (Defines)
set_property include_dirs $include_dirs [current_fileset]
set_property include_dirs $include_dirs [get_filesets sim_1]

set_property verilog_define $defines [current_fileset]
set_property verilog_define $defines [get_filesets sim_1]

############################################
# Set Top Module
############################################
set_property top $top_module [current_fileset]
set_property top $tb_module [get_filesets sim_1]

############################################
# Finish Project Creation
############################################
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

############################################
# Waveform
############################################
add_files -fileset [current_fileset -simset] -norecurse $waveform_file
set_property xsim.view { $waveform_file } [current_fileset -simset]
set_property xsim.simulate.runtime "10us" [current_fileset -simset]

puts "Project setup completed successfully!"



# add_files  {*}$source_files
# add_files -fileset sim_1 $tb_file
# # add_files -fileset constrs_1 $constrains_file
# set_property file_type SystemVerilog [get_files *.v]


# set_property include_dirs $include_dirs [current_fileset]
# set_property include_dirs $include_dirs [get_filesets sim_1]


# set_property verilog_define $defines [current_fileset]
# set_property verilog_define $defines [get_filesets sim_1]


# ############################################
# # Set Top Module
# ############################################
# set_property top $top_module [current_fileset]
# set_property top $tb_module [get_filesets sim_1]

# ############################################
# # Finish Project Creation
# ############################################
# update_compile_order -fileset sources_1
# update_compile_order -fileset sim_1

# ############################################
# # Waveform
# ############################################
# add_files -fileset [current_fileset -simset] -norecurse $waveform_file
# set_property xsim.view { $waveform_file } [current_fileset -simset]
# set_property xsim.simulate.runtime "10us" [current_fileset -simset]

# puts "Project setup completed successfully!"

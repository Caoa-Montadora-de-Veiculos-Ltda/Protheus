#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#Include 'FWMVCDEF.CH'
#INCLUDE "DBINFO.CH"
#INCLUDE "FWBROWSE.CH"
#Include "Colors.ch"
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"
#INCLUDE "SHELL.CH"

#define CRLF chr(13) + chr(10)  

/*/{Protheus.doc} ZFATF038
    Monitor de Notas Fiscais - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF038()

Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character

Static cTitulo := "Monitor de Notas Fiscais - Floor Plan"
Static oBrwZFATF038 := Nil

// popular tabela ZB1 com as notas
Begin Sequence

	If !(FwxFilial("ZB1") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF038")
		Break
		
	EndIf

	DbSelectarea("ZB1")
	ZB1->(DbSetOrder(1))

    oBrwZFATF038 := FWMBrowse():New()
    oBrwZFATF038:SetAlias("ZB1")
    oBrwZFATF038:SetDescription(cTitulo)
	oBrwZFATF038:SetAmbiente(.F.)
	oBrwZFATF038:SetWalkThru(.F.)
    oBrwZFATF038:ForceQuitButton()    

	// CRIAR LEGENDA PARA O CAMPO ZB1_STATUS COM STATUS DE "TRANSMITIDOS" OU "NÃO TRANSMITIDOS" PARA O FLOOR PLAN
	oBrwZFATF038:AddLegend( "ZB1->ZB1_STATUS == '0' "	, "BR_CINZA"	, OemToAnsi("NF Não Enviada ao SAFRA")	)  
	oBrwZFATF038:AddLegend( "ZB1->ZB1_STATUS == '3' "	, "BR_AZUL"		, OemToAnsi("NF Enviada ao SAFRA")		)  
	oBrwZFATF038:AddLegend( "ZB1->ZB1_STATUS == '2' "	, "DISABLE"		, OemToAnsi("NF Recusada pelo SAFRA")  	)  
	oBrwZFATF038:AddLegend( "ZB1->ZB1_STATUS == '1' "	, "ENABLE"		, OemToAnsi("NF Aprovada pelo SAFRA")  	)  

	oBrwZFATF038:AddButton( "Fechar"                        , { || MsAguarde( { | _oSay | CloseBrowse() } , 'Encerrando...' ) } , , 2 , , .F. )
	//oBrwZFATF038:AddButton( "Montar Lote"  			  	  , { || FwMsgRun(,{ | _oSay | U_ZFATF039()/*U_SelNotas( ZB1->ZB1_GRPMON )*/ } , "Buscando Notas Fiscais", "Aguarde..." )  			  } ,,,, .F., 2 )
	oBrwZFATF038:AddButton( "Processar Retorno Faturamento" , { || FwMsgRun(,{ | _oSay | U_ZFATF033( /*@_oSay*/ ) 	 } , "Processando Retorno de Faturamento", "Aguarde..."	) } ,,,, .F., 2 )

	oBrwZFATF038:Refresh(.F.)
    oBrwZFATF038:Activate()

End Sequence

Return

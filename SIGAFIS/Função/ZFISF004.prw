#include "Totvs.ch"

/*/{Protheus.doc} ZFISF004
Relatorio de Entrada e Saidas
@type function
@version 1.00
@author Desconhecido
@since 00/00/0000
/*/
User Function ZFISF004()
	Local nRadio	:=	1
    Local aOpcRadio	:= {;
                            "Relatório Notas Fiscais de Entrada"           ,;
                            "Relatório Notas Fiscais de Entrada Canceladas",;
                            "Relatório Notas Fiscais de Saida"             ,;
						    "Relatório Notas Fiscais de Saida Canceladas"  ,;
                            "Relatório Notas Fiscais de Saida - Consolidado",;    
                            "Relatório Notas Fiscais de Saida Canceladas - Consolidado",;
                            "Relatório Notas Fiscais de Entrada - Consolidado",;
                            "Relatório Notas Fiscais de Entrada Canceladas - Consolidado";                                                 
    }
	   
	DEFINE MSDIALOG oDlg TITLE "Relatórios de Conferência" FROM 100,000 TO 350,400 PIXEL of oMainWnd STYLE DS_MODALFRAME
        oRadio1 := tRadMenu():New(010, 010, aOpcRadio,{|u| iif(PCount() > 0, nRadio:=u, nRadio)}, oDlg,,,,,,,, 290, 050,,,, .T.)
        oBotao2 := tButton():New(090, 030, "Confirmar",oDlg, {|| zOpc(nRadio), oDlg:End()}, 050, 011,,,, .T.)
        oBotao1 := tButton():New(090, 120, "Fechar"   ,oDlg, {|| oDlg:End()}			  , 050, 011,,,, .T.)
	ACTIVATE MSDIALOG oDlg

Return  
   

/*/{Protheus.doc} zOpc
Define qual relatorio vai ser executado conforme selecao do usuario
@type function
@version 1.00
@author Desconhecido
@since 00/00/0000
@param nRadio, numeric, Opcao selecionada
/*/
Static Function zOpc(nRadio)
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001,2020044001"))
   
   Do Case
        Case nRadio == 1 //--Nfs de entrada
	        If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
                FWMsgRun( ,{|| U_ZFISR003() } ,"Carregando tela de impressão Treport de Nfs de entrada!" ,"Por favor aguarde...")
            ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
                FWMsgRun( ,{|| U_ZFISR010() } ,"Carregando tela de impressão Treport de Nfs de entrada!" ,"Por favor aguarde...")
            EndIf

        Case nRadio == 2 //--Nfs de entrada canceladas
	        If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
                FWMsgRun( ,{|| U_ZFISR004() } ,"Carregando tela de impressão Treport de Nfs de entrada canceladas!" ,"Por favor aguarde...")
            ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
                FWMsgRun( ,{|| U_ZFISR013() } ,"Carregando tela de impressão Treport de Nfs de entrada canceladas!" ,"Por favor aguarde...")
            EndIf

        Case nRadio == 3 //--Nfs de saida
	        If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
                FWMsgRun( ,{|| U_ZFISR005() } ,"Carregando tela de impressão Treport de Nfs de saida!" ,"Por favor aguarde...")
            ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
                FWMsgRun( ,{|| U_ZFISR011() } ,"Carregando tela de impressão Treport de Nfs de saida!" ,"Por favor aguarde...")
            EndIF

        Case nRadio == 4 //--Nfs de saida canceladas
	        If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
                FWMsgRun( ,{|| U_ZFISR006() } ,"Carregando tela de impressão Treport de Nfs de saida canceladas!" ,"Por favor aguarde...")
            ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
                FWMsgRun( ,{|| U_ZFISR014() } ,"Carregando tela de impressão Treport de Nfs de saida canceladas!" ,"Por favor aguarde...")
            EndIf
        Case nRadio == 5 //--Nfs de saida Consolidado
	        FWMsgRun( ,{|| U_ZFISR020() } ,"Carregando tela de impressão Treport de Nfs de saida-Consolidado!" ,"Por favor aguarde...")
        Case nRadio == 6 //--Nfs de saida cancelada Consolidado
	        FWMsgRun( ,{|| U_ZFISR021() } ,"Carregando tela de impressão Treport de Nfs de saida cancelada-Consolidado!" ,"Por favor aguarde...") 
        Case nRadio == 7 //--Nfs de entrada  Consolidado
	        FWMsgRun( ,{|| U_ZFISR022() } ,"Carregando tela de impressão Treport de Nfs de entrada-Consolidado!" ,"Por favor aguarde...") 
        Case nRadio == 8 //--Nfs de entrada cancelada Consolidado
	        FWMsgRun( ,{|| U_ZFISR023() } ,"Carregando tela de impressão Treport de Nfs de entrada cancelada-Consolidado!" ,"Por favor aguarde...") 
    EndCase
Return

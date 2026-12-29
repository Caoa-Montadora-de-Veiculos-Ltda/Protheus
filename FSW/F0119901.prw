#INCLUDE "TOTVS.CH"
#INCLUDE 'FWMVCDEF.CH'


/*/{Protheus.doc} F0119901

	Execauto - Gera movimento bancario para um tiulo PA selecionado no contas a pagar

	@author Gilvan Reis
	@since 26/04/2025
*/

User Function F0119901()  

Local bAction	  := Nil
Local nMoedAux	  := 0 
Local cBancoF3    := "SA6"
Local cBanco      := Space(TamSX3("A6_COD")[1])            
Local cAgenciaAdt := Space(TamSX3("A6_AGENCIA")[1])  
Local cNumCon     := Space(TamSX3("A6_NUMCON")[1])
Local cChqAdt     := Space(TamSX3("EF_NUM")[1])
Local cHistor     := Space(TamSX3("EF_HIST")[1])
Local cBenef      := Space(TamSX3("EF_BENEF")[1])

DEFAULT cTitulo := ""
DEFAULT nMoeda  := 1
Default lProvis := .F.  

nMoedAux := nMoeda

IF Alltrim(E2_TIPO) == 'PA' .AND. E2_XSTAPRO == 'B' // B = PA aprovado na rotina de aprovacao de titulos manuais e pendente de gerar dados bancarios
	
	While .T.
		//---------------------------------------------------------------
		// Mostra Get do Banco de Entrada
		//---------------------------------------------------------------
		nOpca := 0
		DEFINE MSDIALOG oDlg FROM 10, 5 TO 27, 60 TITLE "Local de Entrada"
		@	.3,1 TO 07.3,26 OF oDlg
		// BANCO
		@	1.0,2 	Say "Banco : " 
		@	1.0,8  	MSGET cBanco F3 cBancoF3 OF oDlg
		// AGENCIA
		@	2.0,2 	Say "Agência : " 
		@	2.0,8 	MSGET cAgenciaAdt 		
		// CONTA
		@	3.0,2 	Say "Conta : " 
		@	3.0,8 	MSGET cNumCon 			
		// NUMERO CHEQUE
		@	4.0,2 	Say "Núm Cheque:" 
		@	4.0,8 	MSGET cChqAdt 	SIZE 135, 10 OF oDlg
		// HISTORICO
		@	5.0,2 	Say "Historico :    " 
		@	5.0,8 	MSGET cHistor	SIZE 135, 10 OF oDlg
		// BENEFICIARIO
		@	6.0,2 	Say "Beneficiario : " 
		@	6.0,8 	MSGET cBenef		Picture "@S40"		SIZE 135, 10 OF oDlg 

	bAction := {||	nOpca:=1,;
					Iif(!Empty(cBanco).And. !Empty(cAgenciaAdt).And. !Empty(cNumCon).And.;												
					GeraDados(E2_FILIAL,E2_VALOR,E2_NATUREZ,cBanco,cAgenciaAdt,cNumCon,cChqAdt,E2_VENCREA,E2_NOMFOR,E2_HIST,E2_VALOR,E2_PREFIXO,E2_NUM,E2_PARCELA,E2_FORNECE,E2_LOJA),;
					oDlg:End(),;
					nOpca:=0)}

		DEFINE SBUTTON FROM 105,180.1 TYPE 1 ACTION ( Eval(bAction) ) ENABLE OF oDlg
		DEFINE SBUTTON FROM 105,150.1 TYPE 2 ACTION ( oDlg:End()    ) ENABLE OF oDlg

		ACTIVATE MSDIALOG oDlg CENTERED

	Exit
		
	EndDo
Else
	MsgAlert("Este titulo não é um PA ou não foi aprovado na rotina de aprovação de titulos manuais, selecione um titulo do tipo PA valido !!","TOTVS")
Endif

Return Nil

/*
	Execauto - Gera movimento bancario para um tiulo selecionado no contas a pagar
*/

Static Function GeraDados(cFil,nValor,cNaturez,cCodBco,cCodAg,cCodCta,cNumCh,dDtVenc,cCodBenef,cHistor,;
                          nValor,cPrefix,cNumero,cParcela,cClifor,cLoja)

Local nOpc      := 1
Local aFINA100  := {}
Local lRet      := .T.
Local aAreaSE5  := FWGetArea("SE5")
Local aAreaFK5  := FWGetArea("FK5")
 
Private lMsErroAuto := .F.                

	//PAGAR
    If nOpc == 1  

        aFINA100 := {    {"E5_DATA"        ,dDataBase       ,Nil},;
						 {"E5_TIPO"        ,"PA"            ,Nil},;	
						 {"E5_MOEDA"       ,"M1"            ,Nil},;					 
						 {"E5_VALOR"       ,nValor          ,Nil},;
						 {"E5_NATUREZ"     ,cNaturez        ,Nil},;
						 {"E5_BANCO"       ,cCodBco         ,Nil},;
						 {"E5_AGENCIA"     ,cCodAg          ,Nil},;
						 {"E5_CONTA"       ,cCodCta         ,Nil},;
						 {"E5_NUMCHEQ"     ,cNumCh          ,Nil},;
						 {"E5_VENCTO"      ,dDtVenc         ,Nil},;
						 {"E5_RECPAG"      ,"P"             ,Nil},;
						 {"E5_BENEF"       ,cCodBenef       ,Nil},;
						 {"E5_HISTOR"      ,cHistor         ,Nil},;						 
						 {"E5_VLMOED2"     ,nValor          ,Nil},;
						 {"E5_PREFIXO"     ,cPrefix         ,Nil},;
						 {"E5_NUMERO"      ,cNumero         ,Nil},;
						 {"E5_PARCELA"     ,cParcela        ,Nil},;
						 {"E5_CLIFOR"      ,cClifor         ,Nil},;
						 {"E5_DTDIGIT"     ,dDataBase       ,Nil},;
						 {"E5_MOTBX"       ,"NOR"           ,Nil},;
						 {"E5_DTDISPO"     ,dDataBase       ,Nil}}

     
        MSExecAuto({|x,y,z| FinA100(x,y,z)},0,aFINA100,3)
     
        If lMsErroAuto
            MostraErro()
			lRet := .F.
        Else	
			
			SE2->(DbGoTop())
			SE2->(DbSetOrder(1)) //E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
            If SE2->(DbSeek(cFil+cPrefix+cNumero+cParcela+"PA "+cClifor+cLoja))

			   SE2->(RecLock("SE2",.F.))
			   SE2->E2_XSTAPRO := "A"
			   SE2->(MsUnLock())

			Endif

			SE5->(DbSetOrder(7)) // Prefixo + Titulo + Parcela + E5_TIPO+Cli/For + Loja + Sequencia       
    		If SE5->(DbSeek(cFil+cPrefix+cNumero+cParcela+"PA "+cClifor+cLoja))

				SE5->(RecLock("SE5",.F.))
        		SE5->E5_TIPODOC := "PA "

				
				FK5->(DbSetOrder(1)) // FK5_FILIAL + FK5_IDMOV      
    			If FK5->(DbSeek(cFil+SE5->E5_IDORIG))
					FK5->(RecLock("FK5",.F.))
					FK5->FK5_TPDOC := "PA "
					FK5->(MsUnLock())
				Endif

				SE5->(MsUnLock())
				
    		Endif

            MsgAlert("Movimento bancario pagar incluido com sucesso !")
        EndIf  
	Endif   

	FWRestArea(aAreaSE5) 
	FWRestArea(aAreaFK5)

Return lRet

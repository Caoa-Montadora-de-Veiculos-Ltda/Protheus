//Bibliotecas
#Include "TOTVS.ch"
#INCLUDE "RWMAKE.CH"
#INCLUDE "TBICONN.CH"
#include "topconn.ch"
#include "Fileio.ch"
#DEFINE F_BLOCK 1024

/*/{Protheus.doc} F01IDE01

Realiza a leitura de um arquivo CSV gerado via DELERNET e importa os dados para tabelas intermediarias P25/P26

@author Gilvan
@since 06/06/2025

@history 23/10/2026, Edson Bella, Chamado 000893 - P26_CODPRO passa a ser gravado com
         Alltrim(VV1_MODVEI) + Alltrim(VV1_SEGMOD), buscando o veiculo na VV1 pelo chassi
         (coluna 13 do arquivo) em vez da coluna 12 (PRODUTO). Funcao fBuscaProd criada.
@history 27/10/2026, Edson Bella, Reimportacao do mesmo arquivo passa a substituir os registros
         da P25/P26 em vez de incluir novos (funcoes fRecP25 e fRecP26). Documento ja integrado e ignorado.
@history 04/11/2026, Edson Bella, Colunas 59, 60 e 61 do arquivo passam a ser gravadas em P25_FORMUL,
         P25_CANC e P25_DATA. Layout aceita 58 (antigo) ou 61 colunas. Linhas em branco do arquivo
         passam a ser ignoradas.
@history 05/11/2026, Edson Bella, Documento ja integrado (status S) reenviado como cancelamento
         (FORMUL = S e CANC = S) passa a gerar um novo registro na P25/P26 para o F01IDE02 processar
         a exclusao. A busca de P25/P26 passa a considerar o registro mais recente do documento.
@history 05/11/2026, Edson Bella, Numero do documento (coluna 4) passa a ser gravado com zeros a
         esquerda (9 digitos), igual ao F1_DOC. Busca na P25/P26 considera tambem o numero sem zeros
         (registros importados antes desta alteracao).
*/
  
User Function F01IDE01(aEmpSel)

    Local   aArea     := {}
    Local   cDirCsv   := ""
    Local   aArqOri   := {}
    Local   x
    Local   lcontinua := .T.
    Local   ljob      := IsBlind() 
    Local   cArqOri   := ""   
    Local   oDlg
    Local   oSay1
    Local   oGet1
    Local   nOpca       := 0 
    
    Private aMsg        := {}
    Private oTemp
    Private oChkObj2 
    Private lChkObj2    := .F.  
    Private oFontPadrao := TFont():New('Tahoma', , -12)

    Default aEmpSel     := {"01","2010022001"}

    If ljob//Schedule

        fMsgCnsle("[F01IDE01] JOB importacao de notas DEALERNET iniciado")

		If select('SX6') > 0

			RpcClearEnv()

		EndIf
                
		PREPARE ENVIRONMENT EMPRESA aEmpSel[1] FILIAL aEmpSel[2] MODULO "COM"
        
        aArea     := FWGetArea()
        //Busca arquivos no diretorio
        cDirCsv := SuperGetMv( "MV_DIRCSV", .F., 'DEALERNET\\', )
        cDirLid := SuperGetMv( "MV_DIRLID", .F., 'DEALERNET\\IMPORTADOS\\', )
        cDirErr := SuperGetMv( "MV_DIRERR", .F., 'DEALERNET\\ERRO\\', )        
        aArqOri := Directory(cDirCsv+"*.*")

        If Len(aArqOri) > 0

            For x := 1 To Len(aArqOri)
          
                If File(cDirCsv + aArqOri[x][1]) .And. Upper(SubStr(aArqOri[x][1], RAt('.', aArqOri[1][1]) + 1, 3)) == 'CSV' //valida extensão CSV
                    
                    lcontinua := fCriaTbTmp(cDirCsv + aArqOri[x][1],ljob)//cria tabela temporaria com base no arquivo

                    If lcontinua
                        lcontinua := fImporta(cDirCsv + aArqOri[x][1],ljob,oTemp)//Importa os dados para P25/P26
                    Endif
                    
                    IF lcontinua
                        frename(cDirCsv+aArqOri[x][1],cDirLid+aArqOri[x][1], nil, .F.)//Move arquivos lidos com sucesso
                    Else
                        frename(cDirCsv+aArqOri[x][1],cDirErr+aArqOri[x][1], nil, .F.)//Move arquivos com erro de importacao
                    Endif
                    
                    fLogImp(aMsg)//Grava log no diretorio
                // Chamado 746 Desabilitado para nao impactar no JOB que processa os XML
                //Else
                    //fMsgCnsle("[F01IDE01] Arquivo e/ou extensão inválida")

                    //frename(cDirCsv+aArqOri[x][1],cDirErr+aArqOri[x][1], nil, .F.)
                EndIf

            Next
        else
            fMsgCnsle("[F01IDE01] Não foram encontrados arquivos no diretorio")
        EndIf

    Else //Via tela

        aArea     := FWGetArea()
        
        DEFINE MSDIALOG oDlg TITLE "Selecionar arquivo" From 0,0 To 210,630 PIXEL

        @006,006 SAY    oSay1       PROMPT "- Esta rotina tem a finalidade de importar um arquivo CSV com notas de entrada DEALERNET." SIZE 250, 010 PIXEL OF oDlg 
        @018,006 SAY    oSay1       PROMPT "- Os dados processados serão gravados nas tabela intermediarias P25/P26 para futura integração." SIZE 250, 010 PIXEL OF oDlg 

        oChkObj2 := TCheckBox():New(034,010,'Envia Log de processamento? (MV_MAILDEA)', {|u| Iif(PCount() > 0 , lChkObj2 := u, lChkObj2)},oDlg, 150,006,,,oFontPadrao,,,,,.T.,,,)
 
        @055,075 MSGET  oGet1       VAR  cArqOri   SIZE 225, 012 PIXEL OF oDlg 
        @055,006 BUTTON "Busca"     SIZE 060,015 PIXEL OF oDlg ACTION ( cArqOri := tFileDialog( "CSV files (*.csv) ", 'Seleção de Arquivos', , , .F., ), oDlg:Refresh()) 
        @080,080 BUTTON "Processar" SIZE 060,015 PIXEL OF oDlg ACTION ( IIF(!Empty(cArqOri),oDlg:End(), MsgStop("Arquivo vazio ou não encontrado, verifique e tente novamente !!")) ) 
        @080,180 BUTTON "Fechar"    SIZE 060,015 PIXEL OF oDlg ACTION ( nOpca := 2, oDlg:End())

        ACTIVATE MSDIALOG oDlg CENTERED
            
        If !Empty(cArqOri) .AND. nOpca <> 2
          
            //Somente se existir o arquivo e for com a extensão CSV
            If File(cArqOri) .And. Upper(SubStr(cArqOri, RAt('.', cArqOri) + 1, 3)) == 'CSV'

                Processa({||  lcontinua := fCriaTbTmp(cArqOri,ljob) }, "Criando tabela temporaria e exportando dados do arquivo csv...")
                
                IF lcontinua
                    Processa({||  lcontinua := fImporta(cArqOri,ljob, oTemp) }, "Importando...")
                Endif

                IF lChkObj2
                    Processa({||  fEnvResult(aMsg) }, "Enviando log de importação...") 
                Endif
                
                FWAlertSuccess("Processo finalizado, confira os documentos importados na rotina monitor de integrações", "FINALIZADO")
            Else
                MsgStop("Arquivo e/ou extensão inválida!", "Atenção")
            EndIf

        EndIf
    Endif

    IF Len(aArea) > 0
        FWRestArea(aArea)
    Endif

Return

/*/{Protheus.doc} fCriaTbTmp

	Cria uma tabela temporaria com base no arquivo CSV importado

	@author Gilvan Reis
	@since 19/12/2025
*/
Static Function fCriaTbTmp(cArqOri,_ljob)

Local aFields    := {}
Local cAliasTmp  := GetNextAlias()
Local aArea      := GetArea()
Local aLinha     := {}
Local oArquivo
Local lRet       := .T.
Local nLin       := 0
           
    //Cria a temporária
    oTemp := FWTemporaryTable():New(cAliasTmp)
    
    /* Estrutura */
    aAdd(aFields, {"ERP_ORIGEM"         ,  "C", 10, 0}) 
    aAdd(aFields, {"FIL_DEAL"           ,  "C", 10, 0}) 
    aAdd(aFields, {"CNPJ_CAOA"          ,  "C", 14, 0}) 
    aAdd(aFields, {"DOCUMENTO"          ,  "C",  9, 0}) 
    aAdd(aFields, {"SERIE"              ,  "C",  3, 0}) 
    aAdd(aFields, {"TIPO_DOC"           ,  "C",  1, 0}) 
    aAdd(aFields, {"ESPECIE"            ,  "C",  5, 0}) 
    aAdd(aFields, {"FORNECEDOR"         ,  "C",  6, 0}) 
    aAdd(aFields, {"CGC_FOR"            ,  "C", 14, 0}) 
    aAdd(aFields, {"DT_EMISSAO"         ,  "D",  8, 0}) 
    aAdd(aFields, {"DT_DIGIT"           ,  "D",  8, 0}) 
    aAdd(aFields, {"PRODUTO"            ,  "C", 23, 0})
    aAdd(aFields, {"CHASSI"             ,  "C", 25, 0})
    aAdd(aFields, {"ITEM"               ,  "C",  4, 0})
    aAdd(aFields, {"DESC_PROD"          ,  "C", 60, 0})
    aAdd(aFields, {"QUANTIDADE"         ,  "N", 12, 2}) 
    aAdd(aFields, {"VLR_UNIT"           ,  "N", 14, 2}) 
    aAdd(aFields, {"VLR_TOTAL"          ,  "N", 14, 2}) 
    aAdd(aFields, {"CFOP"               ,  "C",  4, 0}) 
    aAdd(aFields, {"VLR_DESCON"         ,  "N",  5, 2}) 
    aAdd(aFields, {"VLR_FRETE"          ,  "N", 14, 2}) 
    aAdd(aFields, {"VLR_DESPES"         ,  "N", 14, 2}) 
    aAdd(aFields, {"VLR_SEGURO"         ,  "N", 14, 2}) 
    aAdd(aFields, {"BASE_PIS"           ,  "N", 14, 2}) 
    aAdd(aFields, {"ALIQ_PIS"           ,  "N",  6, 2}) 
    aAdd(aFields, {"VLR_PIS"            ,  "N", 14, 2}) 
    aAdd(aFields, {"BASE_COF"           ,  "N", 14, 2}) 
    aAdd(aFields, {"ALIQ_COF"           ,  "N",  6, 2}) 
    aAdd(aFields, {"VLR_COF"            ,  "N", 14, 2}) 
    aAdd(aFields, {"BASE_IPI"           ,  "N", 14, 2}) 
    aAdd(aFields, {"ALIQ_IPI"           ,  "N",  6, 2}) 
    aAdd(aFields, {"VLR_IPI"            ,  "N", 14, 2}) 
    aAdd(aFields, {"BASE_ICM"           ,  "N", 14, 2}) 
    aAdd(aFields, {"ALIQ_ICM"           ,  "N",  6, 2}) 
    aAdd(aFields, {"VLR_ICM"            ,  "N", 14, 2}) 
    aAdd(aFields, {"BAS_ICM_ST"         ,  "N", 14, 2}) 
    aAdd(aFields, {"ALI_ICM_ST"         ,  "N",  6, 2}) 
    aAdd(aFields, {"VLR_ICM_ST"         ,  "N", 14, 2}) 
    aAdd(aFields, {"CHV_NFE"            ,  "C", 44, 0}) 
    aAdd(aFields, {"STATUSIMP"          ,  "C",  1, 0}) 
    aAdd(aFields, {"LOGIMP"             ,  "M", 10, 0})
    aAdd(aFields, {"DTIMPO"             ,  "D",  8, 0})  
    aAdd(aFields, {"CST_ICM"            ,  "C",  2, 0}) 
    aAdd(aFields, {"CST_IPI"            ,  "C",  2, 0}) 
    aAdd(aFields, {"CST_PIS"            ,  "C",  2, 0}) 
    aAdd(aFields, {"CST_COF"            ,  "C",  2, 0}) 
    aAdd(aFields, {"NAT_OPER"           ,  "C", 25, 0}) 
    aAdd(aFields, {"ALQ_ISS"            ,  "N",  5, 2}) 
    aAdd(aFields, {"COD_ISS"            ,  "C",  9, 0})     
    aAdd(aFields, {"DOC_ORIGEM"         ,  "C",  9, 0}) 
    aAdd(aFields, {"TIPO_PROD"          ,  "C",  2, 0}) 
    aAdd(aFields, {"UNID_MED"           ,  "C",  2, 0}) 
    aAdd(aFields, {"NCM"                ,  "C", 10, 0}) 
    aAdd(aFields, {"ORIGEM"             ,  "C",  1, 0}) 
    aAdd(aFields, {"ARM_PADRAO"         ,  "C",  3, 0}) 
    aAdd(aFields, {"GRUPO_EST"          ,  "C",  4, 0}) 
    aAdd(aFields, {"ITEM_CONTA"         ,  "C", 11, 0}) 
    aAdd(aFields, {"ARM_RECEB"          ,  "C",  3, 0}) 
    aAdd(aFields, {"INT_RG"             ,  "C",  1, 0}) 
    aAdd(aFields, {"COD_CL_VAL"         ,  "C", 11, 0})
    aAdd(aFields, {"CONTA_CONT"         ,  "C", 20, 0})
    aAdd(aFields, {"FORMUL"             ,  "C",  1, 0})                // Edson Bella - 04/11/2026 - coluna 59
    aAdd(aFields, {"CANC"               ,  "C",  1, 0})                // Edson Bella - 04/11/2026 - coluna 60
    aAdd(aFields, {"DATA_CANC"          ,  "D",  8, 0})                // Edson Bella - 04/11/2026 - coluna 61
    
    oTemp:SetFields( aFields )
    oTemp:AddIndex("1", {"DOCUMENTO","SERIE"} )
    oTemp:Create()
    
    oArquivo := FWFileReader():New(cArqOri)
      
    //Abre o arquivo 
    If (oArquivo:Open())

        If ! (oArquivo:EoF()) 
  
            While (oArquivo:HasLine())

                cLinAtu := oArquivo:GetLine()

                If Empty(StrTran(StrTran(cLinAtu, ";", ""), Chr(13), ""))   // Edson Bella - 04/11/2026 - ignora linha em branco (ex: final do arquivo)
                    nLin++
                    Loop
                EndIf

                If (";;" $ cLinAtu)
                    cLinAtu := StrTran(cLinAtu, ";;", ";'';") //Trata campos enviados vazio para que entre na array evitando erro array out of bounds
                Endif

                If Right(cLinAtu, 1) == ";"                            // Edson Bella - 04/11/2026 - ultima coluna vazia (ex: coluna 61 sem data)
                    cLinAtu += "''"
                Endif

                aLinha  := StrTokArr(cLinAtu, ";")
                nLin++

                If nLin == 1

                    loop //ignora a linha do cabecalho

                //elseif Len(aLinha) == 58 .AND. nLin > 1//Processa somente se o layout estiver com todas as 58 colunas   // Edson Bella - 04/11/2026 - Substituido pela linha abaixo
                elseif (Len(aLinha) == 58 .Or. Len(aLinha) == 61) .AND. nLin > 1//Processa somente layout com 58 (antigo) ou 61 colunas   // Edson Bella - 04/11/2026
                    
                    IF fValidFil(aLinha[3]) 

                        RecLock(cAliasTmp,.T.)
                        
                            (cAliasTmp)->ERP_ORIGEM := aLinha[1]
                            (cAliasTmp)->FIL_DEAL   := aLinha[2]
                            (cAliasTmp)->CNPJ_CAOA  := aLinha[3]
                            //(cAliasTmp)->DOCUMENTO  := aLinha[4]   // Edson Bella - 05/11/2026 - Substituido pela linha abaixo
                            (cAliasTmp)->DOCUMENTO  := PadL(AllTrim(aLinha[4]), 9, "0")   // Edson Bella - 05/11/2026 - 9 digitos com zeros a esquerda
                            (cAliasTmp)->SERIE      := RemoveAsp(aLinha[5])
                            (cAliasTmp)->TIPO_DOC   := aLinha[6]
                            (cAliasTmp)->ESPECIE    := aLinha[7]
                            (cAliasTmp)->FORNECEDOR := aLinha[8] 
                            (cAliasTmp)->CGC_FOR    := aLinha[9] 
                            (cAliasTmp)->DT_EMISSAO := STOD(aLinha[10])
                            (cAliasTmp)->DT_DIGIT   := STOD(aLinha[11])
                            (cAliasTmp)->PRODUTO    := RemoveAsp(aLinha[12])
                            (cAliasTmp)->CHASSI     := aLinha[13]
                            (cAliasTmp)->ITEM       := aLinha[14]
                            (cAliasTmp)->DESC_PROD  := aLinha[15]

                            (cAliasTmp)->QUANTIDADE := Val(REPLACE(aLinha[16], ",", "."))                             
                            (cAliasTmp)->VLR_UNIT   := Val(REPLACE(aLinha[17], ",", "."))  
                            (cAliasTmp)->VLR_TOTAL  := Val(REPLACE(aLinha[18], ",", "."))   
                            (cAliasTmp)->CFOP       := aLinha[19]

                            (cAliasTmp)->VLR_DESCON := Val(REPLACE(aLinha[20], ",", ".")) 
                            (cAliasTmp)->VLR_FRETE  := Val(REPLACE(aLinha[21], ",", "."))                     
                            (cAliasTmp)->VLR_DESPES := Val(REPLACE(aLinha[22], ",", ".")) 
                            (cAliasTmp)->VLR_SEGURO := Val(REPLACE(aLinha[23], ",", "."))

                            //PIS
                            (cAliasTmp)->BASE_PIS := Val(REPLACE(aLinha[24], ",", ".")) 
                            (cAliasTmp)->ALIQ_PIS := Val(REPLACE(aLinha[25], ",", ".")) 
                            (cAliasTmp)->VLR_PIS  := Val(REPLACE(aLinha[26], ",", ".")) 

                            //COF
                            (cAliasTmp)->BASE_COF := Val(REPLACE(aLinha[27], ",", ".")) 
                            (cAliasTmp)->ALIQ_COF := Val(REPLACE(aLinha[28], ",", ".")) 
                            (cAliasTmp)->VLR_COF  := Val(REPLACE(aLinha[29], ",", "."))  
          
                            //IPI
                            (cAliasTmp)->BASE_IPI := Val(REPLACE(aLinha[30], ",", ".")) 
                            (cAliasTmp)->ALIQ_IPI := Val(REPLACE(aLinha[31], ",", ".")) 
                            (cAliasTmp)->VLR_IPI  := Val(REPLACE(aLinha[32], ",", ".")) 

                            //ICMS
                            (cAliasTmp)->BASE_ICM  := Val(REPLACE(aLinha[33], ",", ".")) 
                            (cAliasTmp)->ALIQ_ICM  := Val(REPLACE(aLinha[34], ",", ".")) 
                            (cAliasTmp)->VLR_ICM   := Val(REPLACE(aLinha[35], ",", "."))   

                            //ICMS ST
                            (cAliasTmp)->BAS_ICM_ST := Val(REPLACE(aLinha[36], ",", ".")) 
                            (cAliasTmp)->ALI_ICM_ST := Val(REPLACE(aLinha[37], ",", ".")) 
                            (cAliasTmp)->VLR_ICM_ST := Val(REPLACE(aLinha[38], ",", "."))  

                            //CHV NFE
                            (cAliasTmp)->CHV_NFE    := aLinha[39] 

                            //CST IMPOSTOS
                            (cAliasTmp)->CST_ICM := RemoveAsp(aLinha[40])
                            (cAliasTmp)->CST_IPI := RemoveAsp(aLinha[41])
                            (cAliasTmp)->CST_PIS := RemoveAsp(aLinha[42])
                            (cAliasTmp)->CST_COF := RemoveAsp(aLinha[43])

                            //NAT OPERACAO
                            (cAliasTmp)->NAT_OPER := Alltrim(FWNoAccent(RemoveAsp((aLinha[44]))))

                            //ISS
                            (cAliasTmp)->ALQ_ISS     := Val(aLinha[45])
                            (cAliasTmp)->COD_ISS     := aLinha[46]

                            //DOCUMENTO DE ORIGEM
                            (cAliasTmp)->DOC_ORIGEM := RemoveAsp(aLinha[47])

                            //CADASTRO PRODUTO
                            (cAliasTmp)->TIPO_PROD       := aLinha[48]
                            (cAliasTmp)->UNID_MED        := aLinha[49]
                            (cAliasTmp)->NCM             := aLinha[50]
                            (cAliasTmp)->ORIGEM          := aLinha[51]
                            (cAliasTmp)->ARM_PADRAO      := aLinha[52]
                            (cAliasTmp)->GRUPO_EST       := aLinha[53]
                            (cAliasTmp)->ITEM_CONTA      := aLinha[54]
                            (cAliasTmp)->ARM_RECEB       := aLinha[55]
                            (cAliasTmp)->INT_RG          := aLinha[56]
                            (cAliasTmp)->COD_CL_VAL      := aLinha[57]                            
                            (cAliasTmp)->CONTA_CONT      := aLinha[58]

                            // Edson Bella - 04/11/2026 - Colunas 59, 60 e 61 (somente no layout com 61 colunas)
                            If Len(aLinha) >= 61
                                (cAliasTmp)->FORMUL      := RemoveAsp(aLinha[59])
                                (cAliasTmp)->CANC        := RemoveAsp(aLinha[60])
                                (cAliasTmp)->DATA_CANC   := STOD(RemoveAsp(aLinha[61]))
                            EndIf

                            //STATUS INICIAL
                            (cAliasTmp)->STATUSIMP  := "P" //P=Pendente S=Sucesso E=Erro
                            (cAliasTmp)->LOGIMP     := ""
                            (cAliasTmp)->DTIMPO     := Date()
                        
                        (cAliasTmp)->(MsUnLock())
                        
                    Else
                        
                        If _ljob
                            fMsgCnsle("[F01IDE01] Documento: "+Alltrim(aLinha[4])+" - A filial: "+Alltrim(aLinha[3]) +" enviada no arquivo não foi encontrada no cadastro de empresas do sistema Protheus")                                                
                        else
                            FWAlertError("Linha: "+cvaltochar(nLin) +" - A filial: "+Alltrim(aLinha[3]) +" enviada no arquivo não foi encontrada no cadastro de empresas do sistema Protheus","ERRO")
                        EndIf

                        aadd(aMsg,{" ","Linha: "+cvaltochar(nLin)+" - A filial: "+Alltrim(aLinha[3]) +" enviada no arquivo não foi encontrada no cadastro de empresas do sistema Protheus"})
                        
                    Endif
                Else
                    If _ljob
                        fMsgCnsle("[F01IDE01] Linha: "+cvaltochar(nLin) +" - Layout com quantidade incorreta de colunas ou coluna com dados invalidos, para esta importação são esperadas 58 ou 61 colunas, verifique")                                           
                    Else
                        FWAlertError("Linha: "+cvaltochar(nLin)+" - Layout com quantidade incorreta de colunas ou coluna com dados invalidos, para esta importação são esperadas 58 ou 61 colunas verifique","ERRO")  
                    Endif

                    aadd(aMsg,{"Linha: "+cvaltochar(nLin) ," - Layout com quantidade incorreta de colunas ou coluna com dados invalidos, para esta importação são esperadas 58 ou 61 colunas verifique"})
                Endif      
            EndDo
        Else
            if _ljob
                fMsgCnsle("[F01IDE01] Arquivo não tem conteúdo !")                
            else
                FWAlertError("O Arquivo importado não tem conteúdo !", "Atenção")
            Endif

            aadd(aMsg,{"Arquivo vazio." ,"O Arquivo importado não tem conteúdo !"})
            
            lRet := .F.
        Endif
  
        //Fecha o arquivo
        oArquivo:Close()
    Else
        if _ljob
            fMsgCnsle("[F01IDE01] Arquivo não pode ser aberto!")           
         else
            FWAlertError("Arquivo e/ou extensão inválida ou não pode ser aberto !", "Atenção")
        Endif

         aadd(aMsg,{"" ,"Arquivo não pode ser aberto!"})

        lRet := .F.
    EndIf
  
    RestArea(aArea)

Return lRet

/*/{Protheus.doc} fImporta

	Realiza importacao do arquivo CSV e grava em tabela intermediaria (P25 / P26)

	@author Gilvan Reis
	@since 06/06/2025
*/

Static Function fImporta(cArqOri,_ljob,oTemp)

    Local aArea      := GetArea()
    Local lRet       := .T.
    Local cTable     := ""
    Local cQuery     := ""
    Local cAreaQuery := ""
    Local cDocAnt    := ""
    Local cSerieAnt  := ""
    Local cCodPro    := ""                                      // Edson Bella - 23/10/2026 chamado 000893
    Local aRecP25    := {0, "", ""}                            // Edson Bella - 05/11/2026
    Local nRecP26    := 0
    Local lNovoDoc   := .F.
    Local lDocInt    := .F.
    Local lCancela   := .F.                                     // Edson Bella - 05/11/2026
    Local lNovoReg   := .F.                                     // Edson Bella - 05/11/2026 - inclui novo P25/P26 (cancelamento)
    Local nRecCab    := 0                                       // Edson Bella - 05/11/2026 - RecNo do cabecalho P25 do documento

    Private cLog     := ""

    cTable     := oTemp:GetRealName()
    cAreaQuery := GetNextAlias()

    cQuery := "SELECT * FROM " + cTable +" ORDER BY DOCUMENTO, SERIE "

    DBUseArea(.T., "TOPCONN", TCGenQry(,,cQuery), cAreaQuery, .T., .T.)

    while !(cAreaQuery)->(Eof())

         //Verifica se o documento ja existe na P25 (reimportacao do mesmo arquivo)
         lNovoDoc := Alltrim((cAreaQuery)->DOCUMENTO) <> Alltrim(cDocAnt)

         If lNovoDoc
             aRecP25   := fRecP25((cAreaQuery)->CNPJ_CAOA, (cAreaQuery)->DOCUMENTO, (cAreaQuery)->SERIE, (cAreaQuery)->CGC_FOR)
             lDocInt   := aRecP25[1] > 0 .And. AllTrim(aRecP25[2]) == "S"
             lNovoReg  := .F.                                                       // Edson Bella - 05/11/2026
             nRecCab   := 0                                                         // Edson Bella - 05/11/2026

             // Edson Bella - 05/11/2026 - Cancelamento (FORMUL = S e CANC = S) de documento ja integrado: gera novo registro
             lCancela  := Upper(AllTrim((cAreaQuery)->FORMUL)) == "S" .And. Upper(AllTrim((cAreaQuery)->CANC)) == "S"
             If lDocInt .And. lCancela .And. Upper(AllTrim(aRecP25[3])) <> "S"
                 lDocInt  := .F.
                 lNovoReg := .T.
                 fMsgCnsle("[F01IDE01] Documento: "+Alltrim((cAreaQuery)->DOCUMENTO)+" ja integrado. Gerado novo registro para cancelamento.")
                 aadd(aMsg,{Alltrim((cAreaQuery)->DOCUMENTO) ,"Documento ja integrado. Gerado novo registro para cancelamento."})
             EndIf
             cDocAnt   := (cAreaQuery)->DOCUMENTO
             cSerieAnt := (cAreaQuery)->SERIE

             If lDocInt
                 fMsgCnsle("[F01IDE01] Documento: "+Alltrim((cAreaQuery)->DOCUMENTO)+" ja integrado (status S). Reenvio ignorado.")
                 aadd(aMsg,{Alltrim((cAreaQuery)->DOCUMENTO) ,"Documento ja integrado no Protheus. Reenvio ignorado."})
             EndIf
         EndIf

         //Documento ja integrado: nao altera P25/P26
         If lDocInt
             (cAreaQuery)->(DBSkip())
             Loop
         EndIf

         // Edson Bella - 23/10/2026 chamado 000893 - Codigo do produto obtido pelo chassi na VV1 (VV1_MODVEI + VV1_SEGMOD)
         cCodPro := fBuscaProd((cAreaQuery)->CHASSI, (cAreaQuery)->PRODUTO, (cAreaQuery)->DOCUMENTO)

         //Se o item ja existe substitui a linha, senao inclui
         //nRecP26 := fRecP26((cAreaQuery)->CNPJ_CAOA, (cAreaQuery)->DOCUMENTO, (cAreaQuery)->SERIE, (cAreaQuery)->CGC_FOR, (cAreaQuery)->ITEM)   // Edson Bella - 05/11/2026 - Substituido pela linha abaixo
         nRecP26 := IIf(lNovoReg, 0, fRecP26((cAreaQuery)->CNPJ_CAOA, (cAreaQuery)->DOCUMENTO, (cAreaQuery)->SERIE, (cAreaQuery)->CGC_FOR, (cAreaQuery)->ITEM))   // Edson Bella - 05/11/2026

         If nRecP26 > 0
             P26->(DbGoTo(nRecP26))
             RecLock('P26', .F.)
         Else
             RecLock('P26', .T.)
         EndIf
                        
            P26_ERPORI := (cAreaQuery)->ERP_ORIGEM
            P26_CGCCAO := (cAreaQuery)->CNPJ_CAOA
            P26_NUMDOC := (cAreaQuery)->DOCUMENTO
            P26_SERIE  := (cAreaQuery)->SERIE
            P26_TPDOC  := (cAreaQuery)->TIPO_DOC
            P26_ESPECI := (cAreaQuery)->ESPECIE  
            P26_CODCLI := (cAreaQuery)->FORNECEDOR 
            P26_CGC    := (cAreaQuery)->CGC_FOR 
            P26_DTEMIS := STOD((cAreaQuery)->DT_EMISSAO)
            P26_DTDIGI := STOD((cAreaQuery)->DT_DIGIT)
            //P26_CODPRO := (cAreaQuery)->PRODUTO             // Edson Bella - 23/10/2026 chamado 000893 - Substituido pela linha abaixo
            P26_CODPRO := cCodPro                              // Edson Bella - 23/10/2026 chamado 000893

            P26_CHASSI := (cAreaQuery)->CHASSI
            P26_ITEM   := (cAreaQuery)->ITEM
            P26_DESCRI := (cAreaQuery)->DESC_PROD

            P26_QUANT  := (cAreaQuery)->QUANTIDADE  
            P26_VUNIT  := (cAreaQuery)->VLR_UNIT  
            P26_TOTAL  := (cAreaQuery)->VLR_TOTAL
            P26_CFOP   := (cAreaQuery)->CFOP

            P26_VALDES := (cAreaQuery)->VLR_DESCON   
            P26_VALFRE := (cAreaQuery)->VLR_FRETE                     
            P26_VALDPS := (cAreaQuery)->VLR_DESPES 
            P26_VALSEG := (cAreaQuery)->VLR_SEGURO                     

            //PIS
            P26_BASPIS := (cAreaQuery)->BASE_PIS
            P26_ALQPIS := (cAreaQuery)->ALIQ_PIS
            P26_VALPIS := (cAreaQuery)->VLR_PIS
                        
            //COF
            P26_BASCOF := (cAreaQuery)->BASE_COF
            P26_ALQCOF := (cAreaQuery)->ALIQ_COF
            P26_VALCOF := (cAreaQuery)->VLR_COF 
                        
            //IPI
            P26_BASIPI := (cAreaQuery)->BASE_IPI
            P26_ALQIPI := (cAreaQuery)->ALIQ_IPI
            P26_VALIPI := (cAreaQuery)->VLR_IPI
                        
            //ICMS
            P26_BASICM := (cAreaQuery)->BASE_ICM
            P26_ALQICM := (cAreaQuery)->ALIQ_ICM
            P26_VALICM := (cAreaQuery)->VLR_ICM

            //ICMS ST
            P26_BASIST := (cAreaQuery)->BAS_ICM_ST
            P26_ALQIST := (cAreaQuery)->ALI_ICM_ST
            P26_VALIST := (cAreaQuery)->VLR_ICM_ST

            //CST IMPOSTOS
            P26_CSTICM := (cAreaQuery)->CST_ICM
            P26_CSTIPI := (cAreaQuery)->CST_IPI
            P26_CSTPIS := (cAreaQuery)->CST_PIS
            P26_CSTCOF := (cAreaQuery)->CST_COF

            //NAT OPERACAO
            P26_NATOPE := Alltrim(FWNoAccent((cAreaQuery)->NAT_OPER))

            //ISS
            P26_ALQISS := (cAreaQuery)->ALQ_ISS
            P26_CODISS := (cAreaQuery)->COD_ISS

            //DOCUMENTO DE ORIGEM
            P26_DOCORI := (cAreaQuery)->DOC_ORIGEM

            //CADASTRO DE PRODUTO
            P26_TPPROD := (cAreaQuery)->TIPO_PROD
            P26_UM     := (cAreaQuery)->UNID_MED                            
            P26_NCM    := (cAreaQuery)->NCM            
            P26_ORIGEM := (cAreaQuery)->ORIGEM         
            P26_LOCPAD := "01"    
            P26_GRUPO  := "AFVE"      
            P26_ITEMCT := "OU"     
            P26_LOCREC := "01"      
            P26_INTERG := "N"
            P26_CLVL   := (cAreaQuery)->COD_CL_VAL                                  
            P26_CONTA  := (cAreaQuery)->CONTA_CONT  
                        
            P26->(MsUnlock())
                    
            IF lNovoDoc

                //Se o cabecalho ja existe substitui, senao inclui
                //If aRecP25[1] > 0   // Edson Bella - 05/11/2026 - Substituido pela linha abaixo
                If aRecP25[1] > 0 .And. !lNovoReg                       // Edson Bella - 05/11/2026
                    P25->(DbGoTo(aRecP25[1]))
                    RecLock('P25', .F.)
                Else
                    RecLock('P25', .T.)
                EndIf
                            
                    P25_ERPORI := (cAreaQuery)->ERP_ORIGEM
                    P25_CGCCAO := (cAreaQuery)->CNPJ_CAOA
                    P25_NUMDOC := (cAreaQuery)->DOCUMENTO
                    P25_SERIE  := (cAreaQuery)->SERIE
                    P25_TPDOC  := (cAreaQuery)->TIPO_DOC
                    P25_ESPECI := (cAreaQuery)->ESPECIE                        
                    P25_CODCLI := (cAreaQuery)->FORNECEDOR 
                    P25_CGC    := (cAreaQuery)->CGC_FOR                       
                    P25_DTEMIS := STOD((cAreaQuery)->DT_EMISSAO)
                    P25_DTDIGI := STOD((cAreaQuery)->DT_DIGIT)
                    P25_CHVNFE := (cAreaQuery)->CHV_NFE
                    P25_FORMUL := (cAreaQuery)->FORMUL                 // Edson Bella - 04/11/2026 - coluna 59
                    P25_CANC   := (cAreaQuery)->CANC                   // Edson Bella - 04/11/2026 - coluna 60
                    P25_DATA   := STOD((cAreaQuery)->DATA_CANC)        // Edson Bella - 04/11/2026 - coluna 61
                    P25_STATUS := "P" //P=Pendente S=Sucesso E=Erro
                    P25_LOGIMP := "Nota pendente de integração."
                                                        
                    P25_DESCON := (cAreaQuery)->VLR_DESCON 
                    P25_FRETE  := (cAreaQuery)->VLR_FRETE
                    P25_DESPES := (cAreaQuery)->VLR_DESPES  
                    P25_SEGURO := (cAreaQuery)->VLR_SEGURO    
                                                            
                    //PIS
                    P25_BASPIS := (cAreaQuery)->BASE_PIS                           
                    P25_VLRPIS := (cAreaQuery)->VLR_PIS

                    //COF
                    P25_BASCOF := (cAreaQuery)->BASE_COF                           
                    P25_VLRCOF := (cAreaQuery)->VLR_COF

                    //IPI
                    P25_BASIPI := (cAreaQuery)->BASE_IPI                       
                    P25_VALIPI := (cAreaQuery)->VLR_IPI 

                    //ICMS
                    P25_BASICM := (cAreaQuery)->BASE_ICM                             
                    P25_VLRICM := (cAreaQuery)->VLR_ICM

                    //ICMS ST
                    P25_BASIST := (cAreaQuery)->BAS_ICM_ST                            
                    P25_VLRIST := (cAreaQuery)->VLR_ICM_ST
                                                            
                P25->(MsUnlock())

                nRecCab := P25->(Recno())                               // Edson Bella - 05/11/2026

                cDocAnt   := (cAreaQuery)->DOCUMENTO
                cSerieAnt := (cAreaQuery)->SERIE

                fMsgCnsle("[F01IDE01] Documento: "+Alltrim((cAreaQuery)->DOCUMENTO) + "Importado com sucesso para tabela intermediaria.")
                aadd(aMsg,{Alltrim((cAreaQuery)->DOCUMENTO) ,"Importado com sucesso para tabela intermediaria."})
            Else
                //Atualiza Totalizadores do cabecalho
                //If P25->(DbSeek(FWxFilial('P25') + (cAreaQuery)->DOCUMENTO + (cAreaQuery)->SERIE))   // Edson Bella - 05/11/2026 - Substituido pelas linhas abaixo
                If nRecCab > 0                                          // Edson Bella - 05/11/2026 - posiciona no cabecalho gravado para este documento
                    P25->(DbGoTo(nRecCab))

                    RecLock('P25', .F.)

                    P25->P25_DESCON := (P25->P25_DESCON + (cAreaQuery)->VLR_DESCON  /*Val(REPLACE(aLinha[17], ",", "."))*/)
                    P25->P25_FRETE  := (P25->P25_FRETE  + (cAreaQuery)->VLR_FRETE   /*Val(REPLACE(aLinha[18], ",", "."))*/)
                    P25->P25_DESPES := (P25->P25_DESPES + (cAreaQuery)->VLR_DESPES  /*Val(REPLACE(aLinha[19], ",", "."))*/)
                    P25->P25_SEGURO := (P25->P25_SEGURO + (cAreaQuery)->VLR_SEGURO  /*Val(REPLACE(aLinha[19], ",", "."))*/)

                    //PIS
                    P25->P25_BASPIS := (P25->P25_BASPIS + (cAreaQuery)->BASE_PIS    /*Val(REPLACE(aLinha[21], ",", "."))*/)
                    P25->P25_VLRPIS := (P25->P25_VLRPIS + (cAreaQuery)->VLR_PIS     /*Val(REPLACE(aLinha[23], ",", "."))*/)

                    //COF
                    P25->P25_BASCOF := (P25->P25_BASCOF + (cAreaQuery)->BASE_COF    /*Val(REPLACE(aLinha[24], ",", "."))*/)
                    P25->P25_VLRCOF := (P25->P25_VLRCOF + (cAreaQuery)->VLR_COF     /*Val(REPLACE(aLinha[26], ",", "."))*/)

                    //IPI
                    P25->P25_BASIPI := (P25->P25_BASIPI + (cAreaQuery)->BASE_IPI    /*Val(REPLACE(aLinha[27], ",", "."))*/)
                    P25->P25_VALIPI := (P25->P25_VALIPI + (cAreaQuery)->VLR_IPI     /*Val(REPLACE(aLinha[29], ",", "."))*/)

                    //ICMS
                    P25->P25_BASICM := (P25->P25_BASICM + (cAreaQuery)->BASE_ICM    /*Val(REPLACE(aLinha[30], ",", "."))*/)                             
                    P25->P25_VLRICM := (P25->P25_VLRICM + (cAreaQuery)->VLR_ICM     /*Val(REPLACE(aLinha[32], ",", "."))*/)

                    //ICMS ST                        
                    P25->P25_BASIST := (P25->P25_BASIST + (cAreaQuery)->BAS_ICM_ST   /*Val(REPLACE(aLinha[33], ",", "."))*/)                            
                    P25->P25_VLRIST := (P25->P25_VLRIST + (cAreaQuery)->VLR_ICM_ST   /*Val(REPLACE(aLinha[35], ",", "."))*/) 

                    P25->(MsUnlock())

                EndIf

            Endif                                 

        (cAreaQuery)->(DBSkip())

    EndDo
 
    RestArea(aArea)

Return lRet

/*/{Protheus.doc} fBuscaProd

	Busca o codigo do produto a partir do chassi do veiculo na VV1.
	Codigo do produto = Alltrim(VV1_MODVEI) + Alltrim(VV1_SEGMOD).
	Caso o chassi nao seja encontrado, mantem o produto enviado no arquivo (coluna 12)
	e registra a ocorrencia no log de processamento.

	@author Edson Bella
	@since 23/10/2026
	@history 23/10/2026, Edson Bella, Chamado 000893 - Criacao da funcao
*/
Static Function fBuscaProd(_cChassi, _cProdArq, _cDoc)          // Edson Bella - 23/10/2026 chamado 000893

Local cAliasVV1 := GetNextAlias()
Local cChassi   := Alltrim(_cChassi)
Local cRet      := Alltrim(_cProdArq)

    If !Empty(cChassi)

        BeginSQL alias cAliasVV1

            SELECT VV1.VV1_MODVEI, VV1.VV1_SEGMOD
            FROM %table:VV1% VV1
            WHERE VV1.VV1_FILIAL = %xFilial:VV1%
            AND VV1.VV1_CHASSI = %exp:cChassi%
            AND VV1.%NotDel%

        EndSQL

        If (cAliasVV1)->(!EOF())
            cRet := Alltrim((cAliasVV1)->VV1_MODVEI) + Alltrim((cAliasVV1)->VV1_SEGMOD)
        Else
            fMsgCnsle("[F01IDE01] Documento: "+Alltrim(_cDoc)+" - Chassi: "+cChassi+" nao encontrado na VV1. Mantido produto do arquivo: "+cRet)
            aadd(aMsg,{Alltrim(_cDoc) ,"Chassi "+cChassi+" nao encontrado na VV1. Gravado produto do arquivo: "+cRet})
        EndIf

        (cAliasVV1)->(DbCloseArea())

    Else
        fMsgCnsle("[F01IDE01] Documento: "+Alltrim(_cDoc)+" - Chassi nao informado. Mantido produto do arquivo: "+cRet)
        aadd(aMsg,{Alltrim(_cDoc) ,"Chassi nao informado no arquivo. Gravado produto do arquivo: "+cRet})
    EndIf

Return cRet

/*/{Protheus.doc} fRecP25

	Retorna RecNo, status e cancelamento do cabecalho P25 mais recente do documento, se ja existir

	@author Edson Bella
	@since 27/10/2026
*/
Static Function fRecP25(_cCgcCao, _cDoc, _cSerie, _cCgc)

Local cAliasP25 := GetNextAlias()
Local aRet      := {0, "", ""}                                  // Edson Bella - 05/11/2026
Local cDocPad   := PadL(AllTrim(_cDoc), 9, "0")                                          // Edson Bella - 05/11/2026 - com zeros a esquerda
Local cDocSZ    := IIf(Val(_cDoc) > 0, cValToChar(Val(_cDoc)), AllTrim(_cDoc))           // Edson Bella - 05/11/2026 - sem zeros a esquerda

    BeginSQL alias cAliasP25
        SELECT P25.R_E_C_N_O_ RECP25, P25.P25_STATUS STATUS, P25.P25_CANC CANC
        FROM %table:P25% P25
        WHERE P25.P25_CGCCAO = %exp:AvKey(_cCgcCao,"P25_CGCCAO")%
        AND P25.P25_NUMDOC   IN ( %exp:AvKey(cDocPad,"P25_NUMDOC")%, %exp:AvKey(cDocSZ,"P25_NUMDOC")% )
        AND P25.P25_SERIE    = %exp:AvKey(_cSerie,"P25_SERIE")%
        AND P25.P25_CGC      = %exp:AvKey(_cCgc,"P25_CGC")%
        AND P25.%NotDel%
        ORDER BY P25.R_E_C_N_O_ DESC
    EndSQL

    If (cAliasP25)->(!EOF())
        aRet := {(cAliasP25)->RECP25, (cAliasP25)->STATUS, (cAliasP25)->CANC}   // Edson Bella - 05/11/2026
    EndIf

    (cAliasP25)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fRecP26

	Retorna o RecNo do item P26, se ja existir

	@author Edson Bella
	@since 27/10/2026
*/
Static Function fRecP26(_cCgcCao, _cDoc, _cSerie, _cCgc, _cItem)

Local cAliasP26 := GetNextAlias()
Local nRet      := 0
Local cDocPad   := PadL(AllTrim(_cDoc), 9, "0")                                          // Edson Bella - 05/11/2026 - com zeros a esquerda
Local cDocSZ    := IIf(Val(_cDoc) > 0, cValToChar(Val(_cDoc)), AllTrim(_cDoc))           // Edson Bella - 05/11/2026 - sem zeros a esquerda

    BeginSQL alias cAliasP26
        SELECT P26.R_E_C_N_O_ RECP26
        FROM %table:P26% P26
        WHERE P26.P26_CGCCAO = %exp:AvKey(_cCgcCao,"P26_CGCCAO")%
        AND P26.P26_NUMDOC   IN ( %exp:AvKey(cDocPad,"P26_NUMDOC")%, %exp:AvKey(cDocSZ,"P26_NUMDOC")% )
        AND P26.P26_SERIE    = %exp:AvKey(_cSerie,"P26_SERIE")%
        AND P26.P26_CGC      = %exp:AvKey(_cCgc,"P26_CGC")%
        AND P26.P26_ITEM     = %exp:AvKey(_cItem,"P26_ITEM")%
        AND P26.%NotDel%
        ORDER BY P26.R_E_C_N_O_ DESC
    EndSQL

    If (cAliasP26)->(!EOF())
        nRet := (cAliasP26)->RECP26
    EndIf

    (cAliasP26)->(DbCloseArea())

Return nRet

/*/{Protheus.doc} fValidFil

	Esta função valida se a filial da CAOA enviado no arquivo esta cadastrada na SYS_COMPANY

	@author Gilvan Reis
	@since 06/06/2025
*/
Static Function fValidFil(_CgcCaoa)

Local cAliasFil := GetNextAlias()
Local lcontinua := .F.

    BeginSQL alias cAliasFil

        SELECT SM0.M0_CGC
        FROM SYS_COMPANY SM0         

        WHERE SM0.M0_CGC = %exp:_CgcCaoa%
        AND SM0.%NotDel%                
        
    EndSQL

    (cAliasFil)->(DbGoTop())

	IF (cAliasFil)->(!EOF())

        lcontinua := .T.

    Endif

    (cAliasFil)->(DbCloseArea())

Return lcontinua

/*/{Protheus.doc} fMsgCnsle

    Imprime mensagem no Console.log

	@author Luiz Junior
	@since 20/11/2025
*/
Static function fMsgCnsle( ctxt as character )
   Default ctxt := ""

   Conout(ctxt)

Return(nil)


/*/{Protheus.doc} fEnvResult

Envia Resultado da importação por email

@author: Gilvan
@since: 23/12/2025
@Obs: 
*/
Static Function fEnvResult(aResut)

Local cHtml    := ""
Local _cRot    := "F01IDE01"
Local cObs     := ""
Local x        := 0
Local cRecMail := SuperGetMv( "MV_MAILDEA", .F., "", ) 

cHtml +=" <HTML>

For x := 1 To len(aResut)

    cHtml +=" <table border='1'>         
    cHtml +="   <tr>                                 
    cHtml +="	    <th>Documento</th>                  
    cHtml +="	    <td colspan='2'>"+aResut[x][1]+"</td> 
    cHtml +="	</tr>                                
    cHtml +="   <tr>                              
    cHtml +="	    <th>Observação</th>           
    cHtml +="		<td colspan='2'>"+aResut[x][2]+"</td> 
    cHtml +="	</tr>  
    cHtml +="</table> 
    cHtml +="</br>

Next
     
U_ZGENMAIL(cRecMail,,"Log de Importação CSV DEALERNET",cHtml,,.F.,.T.,_cRot,cObs,) 

Return

/*/{Protheus.doc} fLogImp

Grava um log txt na system

@author: Gilvan
@since: 23/12/2025
@Obs: 
*/
Static Function fLogImp(aMsg)

   Local nHandle 
   Local cPasta   := ""
   Local cLogTxt  := ""
   Local cArquivo := ""
   Local cDirLog  := SuperGetMv( "MV_LOGDEA", .F., 'DEALERNET/LOG/', )
   Local x

   For x := 1 To len(aMsg)  
        cLogTxt += aMsg[x][1] +" - "+aMsg[x][2] + CRLF
   Next
     
    cPasta   := /*GetSrvProfString("StartPath","")*/+cDirLog
    cArquivo := "log_csv_dealernet.txt"

    //Cria o arquivo de logs
    nHandle := FCREATE(cPasta + cArquivo)
    fclose(nHandle)
    
    if nHandle = -1
        fMsgCnsle("[F01IDE01] Erro ao criar arquivo - ferror " + Str(Ferror()))
    else
        nHandle := fopen(cPasta + cArquivo , FO_READWRITE + FO_SHARED )
        If nHandle == -1
            fMsgCnsle('[F01IDE01] Erro de abertura : FERROR '+str(ferror(),4))
        Else
            FSeek(nHandle, 0, FS_END)         // Posiciona no fim do arquivo
            FWrite(nHandle, cLogTxt, F_BLOCK) // Insere texto no arquivo
            fclose(nHandle)                   // Fecha arquivo
        Endif
    Endif

Return

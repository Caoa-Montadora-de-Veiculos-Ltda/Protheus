#Include "Protheus.Ch"
#Include "TOTVS.Ch"
#include "fileio.ch"

/*/{Protheus.doc} AF060FIL

O ponto de entrada AF060FIL é utilizado para customizar filtros aplicados na rotina de Transferência de Ativos 
permitindo definir condições específicas que limitam os registros a serem considerados na transferência

@author Gilvan
@since 19/08/2025

*/
User Function AF060FIL()

    Local aArea   := GetArea()
    Local cDirIni := GetTempPath()
    Local cTipArq := "Arquivos com separações (*.csv)"//"Todas extensões (*.*) | Arquivos texto (*.txt) | Arquivos com separações (*.csv)"
    Local cTitulo := "Seleção de Arquivo"
    Local lSalvar := .F.
    Local cArqSel := ""
    Local cFil    := ""
    Local cProds  := ""

    IF MsgNoYes("Deseja filtrar os ativos de acordo com um arquivo externo ?","FILTRA")
        
        cArqSel := tFileDialog(;
                               cTipArq,;  
                               cTitulo,;  
                                      ,;         
                               cDirIni,;  
                               lSalvar,;  
                                       ;          
                                       )
    
        If ! Empty(cArqSel) .And. File(cArqSel)

            If File(cArqSel)
                Processa({|| cProds := fImporta(cArqSel) }, 'Importando...')
            EndIf
        EndIf

    Endif 
    RestArea(aArea)
 
    IF !Empty(cProds)
        cFil := "N3_CBASE $ "+"'"+Substr(cProds,1,Len(cProds)-1)+"'"
    Endif
 
Return cFil

/*/{Protheus.doc} fImporta

Processa o arquivo

@author Gilvan
@since 19/08/2025
@Obs: Codigo do ativo devera estar na segunda coluna do arquivo
*/
Static Function fImporta(cArqSel)

    Local cLinAtu    := ""
    Local _cFil      := ""
    Local aLinha     := {}
    Local nLin       := 0
    Local oArquivo
     
    Private cLog     := ""
        
    oArquivo := FWFileReader():New(cArqSel)
      
    If (oArquivo:Open())
  
        If ! (oArquivo:EoF())
            
            oArquivo:Close()
            oArquivo := FWFileReader():New(cArqSel)
            oArquivo:Open()
   
            While (oArquivo:HasLine())

                cLinAtu := oArquivo:GetLine()
                aLinha  := StrTokArr(cLinAtu, ";")

                nLin++

                If nLin > 1
                                 
                    _cFil += aLinha[2]+"/"

                Endif

            EndDo

        Endif
    Endif

Return _cFil
